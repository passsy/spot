// ignore_for_file: depend_on_referenced_packages

import 'dart:async';
import 'dart:developer' as developer;

import 'package:clock/clock.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/foundation.dart';
// material_ui requires Flutter 3.47, spot still supports Flutter 3.22
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nanoid2/nanoid2.dart';
import 'package:spot/src/flutter/frame_clock.dart';
import 'package:spot/src/screenshot/screenshot.dart';
import 'package:spot/src/spot/tree_snapshot.dart';
import 'package:spot/src/timeline/html/print_html.dart';
import 'package:spot/src/timeline/print_console.dart';
import 'package:spot/src/utils/ci.dart';
import 'package:spot/src/utils/invoker.dart';
import 'package:spot/src/utils/stack_trace_frames.dart';
import 'package:stack_trace/stack_trace.dart';

TimelineMode _globalTimelineMode =
    getTimelineModeFromEnv() ?? TimelineMode.reportOnError;

/// Returns the global timeline mode than can be used across multiple tests
TimelineMode get globalTimelineMode => _globalTimelineMode;

set globalTimelineMode(TimelineMode value) {
  // Setting the mode at the top of main() is spot's earliest possible use,
  // before any test ran. When it runs before the binding exists, the counting
  // starts at the next spot use instead.
  FrameClock.startCounting();
  final test = getLiveTest();
  if (test != null) {
    throw StateError('''
Cannot change global timeline mode within a test.
Use "timeline.mode" instead.
Example: timeline.mode = $value;
      ''');
  }
  _globalTimelineMode = value;
}

/// Use --dart-define=SPOT_TIMELINE_MODE=live|always|reportOnError|off to set the [TimelineMode]
/// for all tests
TimelineMode? getTimelineModeFromEnv() {
  final mode = const String.fromEnvironment('SPOT_TIMELINE_MODE').toLowerCase();
  return switch (mode) {
    'live' => TimelineMode.live,
    'always' => TimelineMode.always,
    'reportOnError' => TimelineMode.reportOnError,
    // ignore: deprecated_member_use_from_same_package
    'record' => TimelineMode.record,
    'off' => TimelineMode.off,
    _ => null,
  };
}

/// Real time the framework spent building, laying out and painting frames.
int _frameGenerationMicros = 0;

/// Real time that passed between frames, which is the test's own work.
int _testWorkMicros = 0;

/// What the last frame alone cost to generate, `null` when it was not seen
/// from the start.
int? _lastFrameGenerationMicros;

/// Whether the frame being drawn had its start measured.
bool _sawFrameStart = false;

/// How far the test's clock moved into the last frame.
Duration _lastFrameClockStep = Duration.zero;
Duration _lastFrameTimeStamp = Duration.zero;

/// Runs while the framework is inside a frame, and while it is not.
///
/// Stopwatches rather than clocks: this has to be real elapsed time, and
/// `clock.now()` is the simulated one inside `fakeAsync` while `DateTime.now()`
/// is not monotonic.
final Stopwatch _insideFrame = Stopwatch();
final Stopwatch _betweenFrames = Stopwatch();

/// Closes the bracket around every frame the process draws.
///
/// A transient callback runs in `handleBeginFrame`, before build, layout and
/// paint. A persistent one runs in `handleDrawFrame`, after them. Between the
/// two is the framework generating a frame; between one frame's end and the
/// next one's start is the test doing its own work.
///
/// Only the costs are measured here. How many frames went by is [FrameClock]'s
/// answer, which counts for the whole process off a callback of its own.
///
/// Persistent frame callbacks cannot be removed again, so this one is installed
/// once and does nothing while [_measuringFrames] is `false`.
void _installFrameEndCallback() {
  if (_frameEndCallbackInstalled) {
    return;
  }
  _frameEndCallbackInstalled = true;

  SchedulerBinding.instance.addPersistentFrameCallback((_) {
    _insideFrame.stop();
    // Without the matching frame start there is nothing to measure against,
    // which happens for the first frame after the scheduler went idle.
    _lastFrameGenerationMicros = _sawFrameStart
        ? _insideFrame.elapsedMicroseconds
        : null;
    _frameGenerationMicros += _lastFrameGenerationMicros ?? 0;
    _sawFrameStart = false;
    _betweenFrames
      ..reset()
      ..start();
    _armFrameStart();
    SchedulerBinding.instance.addPostFrameCallback((_) => _disarmIfIdle());
  });
}

/// Whether the persistent callback that closes a frame is on the scheduler.
bool _frameEndCallbackInstalled = false;

/// The transient callback waiting for the next frame to begin, if any.
int? _pendingFrameStartId;

/// Whether a test is running that wants its frames measured.
bool _measuringFrames = false;

/// Puts a callback in front of the next frame, if one is wanted.
///
/// Re-armed after every frame because transient callbacks fire once.
///
/// `scheduleNewFrame: false` is what makes it safe. The usual
/// `scheduleFrameCallback` requests a frame, which would leave one permanently
/// scheduled, inflate the frame count and stop `pumpAndSettle` from ever
/// settling.
void _armFrameStart() {
  if (!_measuringFrames || _pendingFrameStartId != null) {
    return;
  }
  // Only under the binding that draws frames on demand. A live binding keeps
  // drawing from a real vsync, so nothing at the end of a frame says whether
  // another one is coming, and the callback would still be armed when
  // flutter_test checks for leftovers.
  if (SchedulerBinding.instance is! AutomatedTestWidgetsFlutterBinding) {
    return;
  }
  _pendingFrameStartId = SchedulerBinding.instance.scheduleFrameCallback((
    timeStamp,
  ) {
    _pendingFrameStartId = null;
    _sawFrameStart = true;
    _betweenFrames.stop();
    _testWorkMicros += _betweenFrames.elapsedMicroseconds;
    _betweenFrames.reset();
    _lastFrameClockStep = timeStamp - _lastFrameTimeStamp;
    _lastFrameTimeStamp = timeStamp;
    _insideFrame
      ..reset()
      ..start();
  }, scheduleNewFrame: false);
}

/// Takes the pending callback back off the scheduler.
///
/// `flutter_test` fails a test that leaves a transient callback behind, on the
/// grounds that it is an animation still running after the tree was disposed.
/// A permanently armed callback is exactly that, so measuring only lasts as
/// long as the test does.
void _stopMeasuringFrames() {
  _measuringFrames = false;
  _cancelPendingFrameStart();
  _insideFrame.stop();
  _betweenFrames.stop();
}

/// Drops the armed callback once no further frame is coming.
///
/// Runs at the end of every frame. `flutter_test` checks for leftover
/// transient callbacks straight after the test body, well before any teardown,
/// so the callback cannot simply be cleaned up when the timeline ends.
void _disarmIfIdle() {
  if (SchedulerBinding.instance.hasScheduledFrame) {
    return;
  }
  _cancelPendingFrameStart();
}

void _cancelPendingFrameStart() {
  final id = _pendingFrameStartId;
  if (id != null) {
    SchedulerBinding.instance.cancelFrameCallbackWithId(id);
    _pendingFrameStartId = null;
  }
}

final Map<LiveTest, Timeline> _timelines = {};

/// Returns the current timeline for the test or creates a new one if
/// it doesn't exist.
Timeline get timeline {
  final LiveTest? test = getLiveTest();
  if (test == null) {
    throw StateError('timeline must be called within a test');
  }
  final timeline = _timelines[test];
  if (timeline != null) {
    // existing timeline
    return timeline;
  }

  // create new timeline
  // A timeline coming alive is spot in use, and the earliest moment a test
  // that sets timeline.mode before its first assertion shows it.
  FrameClock.startCounting();
  final newTimeline = _Timeline._(test);

  addTearDown(() async {
    await newTimeline._onPostTest();
    _timelines.remove(test);
  });

  _timelines[test] = newTimeline;
  return newTimeline;
}

/// Allows for tracking a timeline of events during a test.
///
/// Usage:
/// ```dart
/// void main() {
///  globalTimelineMode = TimelineMode.live;
///
///  testWidgets('Test 1', (tester) async {
///    // ...
///  });
///
///  testWidgets('Test 2', (tester) async {
///    // ...
///  });
/// }
/// ```
/// See also:
/// - [TimelineMode] for the available modes.
abstract interface class Timeline {
  /// The test that the timeline is associated with.
  LiveTest get test;

  /// The events that have recording during the test.
  List<TimelineEvent> get events;

  /// How many frames the test has rendered since the timeline started.
  ///
  /// Counts every frame, not just the ones an event was recorded in. It is a
  /// direct measure of what a test costs: a `pumpAndSettle` where a single
  /// `pump` would do shows up here as hundreds of frames.
  int get renderedFrameCount;

  /// The mode of the timeline. Defaults to [TimelineMode.reportOnError].
  TimelineMode get mode;

  set mode(TimelineMode value);

  /// Adds an event to the timeline.
  ///
  /// Returns a unique identifier for the event which can be used to update
  /// its details later.
  TimelineEventId addEvent({
    required String details,
    required String eventType,
    Screenshot? screenshot,
    Frame? initiator,
    Color? color,
  });

  /// Removes a previously added event from the timeline.
  void removeEvent(TimelineEventId id);

  /// Allows updating an event with more information after it has been added.
  ///
  /// With this message assertions can be added and later updated when they
  /// failed with additional information about the error.
  void updateEvent({
    required TimelineEventId id,
    String? eventType,
    String? details,
    Screenshot? screenshot,
    Color? color,
    String? description,
  });

  /// Adds a function that processes a pending [Screenshot] to be processed at a later time (or never).
  ///
  /// To speed up processing, the screenshots are only processed when actually needed in a report (console or html).
  void addScreenshotProcessing(Future<void> Function() process);

  /// Adds a function that will be called after the test completed and the timeline has been rendered.
  ///
  /// Use it instead of `addTearDown` from `flutter_test` to ensure that the timeline is rendered before
  void addTearDown(FutureOr<void> Function() tearDown);

  /// Records the frame of the next event in full, for debugging.
  ///
  /// To keep passing tests fast, a frame is recorded lightly and its widgets
  /// are described when the report is written. A widget that holds a
  /// `TextEditingController`, an `AnimationController` or another mutable
  /// object then shows that object as it is at the end of the test. Recorded
  /// in full, every widget and every render object is described while the
  /// frame is current, so the report shows the values of that frame.
  ///
  /// Call it right before the step you are debugging. It slows the test down,
  /// so remove it once you are done.
  ///
  /// See also:
  /// - [captureRemainingFramesInFull] to record every frame that follows.
  void captureNextFrameInFull();

  /// Records the frames of all following events in full, for debugging.
  ///
  /// Like [captureNextFrameInFull], until the test ends. Every event then
  /// pays for describing the whole tree, so remove it once you are done.
  void captureRemainingFramesInFull();
}

/// The actual implementation of the [Timeline].
final class _Timeline extends Timeline {
  _Timeline._(this.test)
    : _renderedFramesAtStart = FrameClock.frameNumberInProcess,
      _generationMicrosAtStart = _frameGenerationMicros,
      _testWorkMicrosAtStart = _testWorkMicros {
    _installFrameEndCallback();
    _measuringFrames = true;
    _armFrameStart();
    _startCapturingFlutterErrors();
  }

  /// [FrameClock] when this timeline started.
  ///
  /// The clock runs for the whole process, this is what makes the numbers
  /// relative to this test.
  final int _renderedFramesAtStart;

  /// The two wall-clock totals when this timeline started, for the same reason
  /// as [_renderedFramesAtStart]: the counters run for the whole process.
  final int _generationMicrosAtStart;
  final int _testWorkMicrosAtStart;

  @override
  int get renderedFrameCount =>
      FrameClock.frameNumberInProcess - _renderedFramesAtStart;

  /// The test that the timeline is associated with.
  @override
  final LiveTest test;

  /// The first error [FlutterError.onError] saw that the test did not take
  /// with `takeException()`, which is the only place the exception that failed
  /// the test survives.
  ///
  /// By the time the timeline is rendered, `test.errors` holds nothing but
  /// 'Test failed. See exception logs above.' with an empty stack trace.
  /// flutter_test dumps the real exception to the console and reports that
  /// placeholder to the test framework in its place, so reading it back from
  /// the test is not an option.
  FlutterErrorDetails? _firstFlutterError;

  /// The widget tree as it stood the moment the test failed.
  ///
  /// Kept because the failure event is built during teardown, which is long
  /// after.
  WidgetTreeSnapshot? _treeWhenTestFailed;

  /// The screen as it stood the moment the test failed.
  ///
  /// A test's own teardown runs before the timeline teardown and may pump a
  /// different frame. Capturing synchronously from the error handler keeps the
  /// failure frame available for the final event even then.
  Screenshot? _screenshotWhenTestFailed;
  FlutterExceptionHandler? _previousOnError;
  FlutterExceptionHandler? _installedOnError;

  void _startCapturingFlutterErrors() {
    _previousOnError = FlutterError.onError;
    _installedOnError = (details) {
      // The first error ends the test and whatever follows is its fallout,
      // unless the test took it with `takeException()` and carried on.
      if (_firstFlutterError == null || _testTookFirstFlutterError()) {
        _firstFlutterError = details;
        _treeWhenTestFailed = _currentTreeSnapshotOrNull();
        _screenshotWhenTestFailed = _failureScreenshotSync();
        _recordFailureFrame();
      }
      _previousOnError?.call(details);
    };
    FlutterError.onError = _installedOnError;
  }

  /// Whether the test consumed [_firstFlutterError] with `takeException()`,
  /// which makes it an expected error and not the reason the test failed.
  ///
  /// Called when another error arrives. flutter_test has no way to ask whether
  /// an exception is still pending, only `takeException()` which also removes
  /// it. So it is taken and, when there was one, handed straight back to the
  /// handler it came from, which stores it again.
  ///
  /// Only under the automated binding. The live binding dumps an exception to
  /// the console every time it is handed one, and a plain test has no binding
  /// holding exceptions at all. Both keep the first error.
  bool _testTookFirstFlutterError() {
    final binding = SchedulerBinding.instance;
    if (binding is! AutomatedTestWidgetsFlutterBinding) {
      return false;
    }
    if (binding.takeException() == null) {
      return true;
    }
    _previousOnError?.call(_firstFlutterError!);
    return false;
  }

  void _stopCapturingFlutterErrors() {
    // A widget test's binding puts its own handler back once the test is over.
    // A plain test has no binding doing that, so it is done here.
    if (identical(FlutterError.onError, _installedOnError)) {
      FlutterError.onError = _previousOnError;
    }
  }

  /// The events that have recording during the test.
  @override
  List<TimelineEvent> get events => List.unmodifiable(_events);
  final List<_LazyEvent> _events = [];
  WidgetTreeSnapshot? _lastEventTreeSnapshot;
  int _currentFrameNumber = 0;

  /// What a report shows of each frame an event was recorded in.
  ///
  /// Kept per snapshot, because that is what a frame is to the timeline: the
  /// events of one frame share a snapshot, and the failure event looks up the
  /// frame it failed in long after it was recorded.
  final Expando<_FrameTrees> _frameTrees = Expando();

  TimelineMode _mode = _globalTimelineMode;

  /// The mode of the timeline. Defaults to [TimelineMode.reportOnError].
  @override
  TimelineMode get mode => _mode;

  @override
  set mode(TimelineMode value) {
    if (value == _mode) {
      return;
    }
    debugPrint(switch (value) {
      TimelineMode.live =>
        '🔴 - Live! Shows all timeline events as they happen',
      TimelineMode.always => '🔴 - Always shows the timeline',
      TimelineMode.reportOnError =>
        '🔴 - Shows the timeline when the test fails',
      // ignore: deprecated_member_use_from_same_package
      TimelineMode.record => '🔴 - Recording, but only showing on test failure',
      TimelineMode.off => '⏸︎ - Timeline recording is off',
    });

    _mode = value;
  }

  /// Adds an event to the timeline.
  ///
  /// Returns a unique identifier for the event which can be used to update
  /// its details later.
  @override
  TimelineEventId addEvent({
    required String details,
    required String eventType,
    Screenshot? screenshot,
    Frame? initiator,
    Color? color,
  }) {
    final id = TimelineEventId.random();
    // A pump usually follows an assertion, and by now the scheduler may have
    // gone idle and dropped the armed callback.
    _armFrameStart();
    if (mode == TimelineMode.off) {
      // Capturing the tree is what an event costs, and a switched off timeline
      // drops the event anyway. The id belongs to no event either way, so an
      // `updateEvent` for it throws here exactly as it did before.
      return id;
    }
    final treeSnapshot = currentWidgetTreeSnapshot();
    if (!identical(treeSnapshot, _lastEventTreeSnapshot)) {
      _lastEventTreeSnapshot = treeSnapshot;
      _currentFrameNumber++;
    }
    final frameTrees = _frameTreesOf(treeSnapshot);
    _recordFrame(frameTrees, screenshot, full: _wantsFullRenderProperties);
    final stack = StackTrace.current;
    final event = _LazyEvent(
      id: id,
      frameNumber: _currentFrameNumber,
      renderedFrameNumber: renderedFrameCount,
      frameGenerationMicros: _lastFrameGenerationMicros,
      testWorkMicros: _betweenFrames.elapsedMicroseconds,
      frameClockStep: _lastFrameClockStep,
      totalGenerationMicros: _frameGenerationMicros - _generationMicrosAtStart,
      totalTestWorkMicros: _testWorkMicros - _testWorkMicrosAtStart,
      details: details,
      screenshot: screenshot,
      findInitiator: () => mostRelevantCaller(
        trace: Trace.from(stack),
        fallback: initiator ?? screenshot?.initiator,
      ),
      timestamp: clock.now(),
      // Deliberately not clock.now(). Inside fakeAsync that returns the
      // simulated time, which is what `timestamp` already is. This is the one
      // place that wants the time that actually passed.
      wallTime: DateTime.now(),
      color: color ?? Colors.white,
      treeSnapshot: treeSnapshot,
      frameTrees: frameTrees,
      eventType: TimelineEventType(label: eventType, color: color),
    );
    _addRawEvent(event);
    return id;
  }

  /// Whether every event records full render-object diagnostics up front.
  ///
  /// Modes that always write a report pay for `debugFillProperties` on every
  /// frame; `reportOnError` keeps passing frames lightweight and only upgrades
  /// the failing frame.
  bool get _wantsFullRenderProperties =>
      mode == TimelineMode.always || mode == TimelineMode.live;

  bool _captureNextFrameInFull = false;
  bool _captureRemainingFramesInFull = false;

  @override
  void captureNextFrameInFull() {
    _captureNextFrameInFull = true;
  }

  @override
  void captureRemainingFramesInFull() {
    _captureRemainingFramesInFull = true;
  }

  /// Records [frameTrees] while its frame is current, in full when the test
  /// asked for it.
  void _recordFrame(
    _FrameTrees frameTrees,
    Screenshot? screenshot, {
    required bool full,
  }) {
    // A past frame can no longer be described as it was.
    if (frameTrees.snapshot.isFromThisFrame) {
      if (_captureNextFrameInFull || _captureRemainingFramesInFull) {
        _captureNextFrameInFull = false;
        frameTrees.inFull = true;
      }
    }
    frameTrees.record(screenshot, full: full);
  }

  /// The trees of the frame [treeSnapshot] was taken in, shared by all of its
  /// events.
  _FrameTrees _frameTreesOf(WidgetTreeSnapshot treeSnapshot) {
    return _frameTrees[treeSnapshot] ??= _FrameTrees(treeSnapshot);
  }

  /// Removes a previously added event from the timeline.
  @override
  void removeEvent(TimelineEventId id) {
    final event = _events.firstOrNullWhere((event) => event.id == id);
    if (event == null) {
      throw StateError("Event with id '${id.value}' not found");
    }
    _events.remove(event);
  }

  @override
  void updateEvent({
    required TimelineEventId id,
    Object? eventType = _undefined,
    Object? details = _undefined,
    Object? screenshot = _undefined,
    Object? color = _undefined,
    Object? description = _undefined,
  }) {
    final event = _events.firstOrNullWhere((event) => event.id == id);
    if (event == null) {
      throw StateError("Event with id '${id.value}' not found");
    }

    if (!event.treeSnapshot.isFromThisFrame) {
      throw StateError(
        'You can not update an event after a new frame has been rendered',
      );
    }

    // ignore: cast_nullable_to_non_nullable
    final updatedColor = color == _undefined ? event.color : color as Color;
    final updatedDetails =
        // ignore: cast_nullable_to_non_nullable
        details == _undefined ? event.details : details as String;
    final updatedEventType = eventType == _undefined
        ? event.eventType
        : TimelineEventType(
            // ignore: cast_nullable_to_non_nullable
            label: eventType as String,
            color: updatedColor,
          );
    final updatedScreenshot = screenshot == _undefined
        ? event.screenshot
        : screenshot as Screenshot?;

    // Still the same frame, checked above, so the widgets can still be
    // measured in a new screenshot.
    event.frameTrees.record(
      updatedScreenshot,
      full: _wantsFullRenderProperties,
    );
    final index = _events.indexOf(event);
    _events[index] = event.copyWith(
      details: updatedDetails,
      eventType: updatedEventType,
      color: updatedColor,
      screenshot: updatedScreenshot,
    );
  }

  /// Adds an event to the timeline.
  void _addRawEvent(_LazyEvent event) {
    if (mode == TimelineMode.off) {
      return;
    }
    _events.add(event);
    if (mode == TimelineMode.live) {
      printEventToConsole(event);
    }
  }

  final List<Future<void> Function()> _toBeProcessedScreenshots = [];

  /// Adds a function that processes a pending [Screenshot] to be processed at a later time (or never).
  ///
  /// To speed up processing, the screenshots are only processed when actually needed in a report (console or html).
  @override
  void addScreenshotProcessing(Future<void> Function() process) {
    _toBeProcessedScreenshots.add(process);
  }

  // ignore: avoid_futureor_void
  final List<FutureOr<void> Function()> _tearDowns = [];

  @override
  void addTearDown(FutureOr<void> Function() tearDown) {
    _tearDowns.add(tearDown);
  }

  /// Processes all pending screenshots
  Future<void> processPendingScreenshots() async {
    if (_toBeProcessedScreenshots.isEmpty) {
      return;
    }
    for (final process in _toBeProcessedScreenshots.toList()) {
      await process();
    }
  }

  /// Records whatever failed the test as the final event of the timeline.
  ///
  /// Only spot's own assertions report their failure through [addEvent]. A
  /// plain `expect`, or anything else the test throws, never reaches the
  /// timeline, so without this the report ends at the last thing that worked
  /// and never shows what went wrong.
  ///
  /// The failure gets a frame of its own at the end. No frame is pumped
  /// between the last event and the failure, so it would otherwise be filed
  /// under the preceding frame and sit behind the assertions that passed.
  Future<void> _addTestFailureEvent() async {
    if (mode == TimelineMode.off || test.state.result.isPassing) {
      return;
    }
    final failure = _testFailure();
    if (failure == null) {
      return;
    }
    final lastEvent = _events.lastOrNull;
    // The tree the test failed on, rather than whatever teardown is looking at
    // by now.
    final treeSnapshot =
        _treeWhenTestFailed ??
        _currentTreeSnapshotOrNull() ??
        lastEvent?.treeSnapshot;
    if (treeSnapshot == null) {
      // A test that never built a widget has no frame to show the failure in,
      // and its report would be empty either way.
      return;
    }
    // Flutter failures are captured at the instant they are reported. The
    // asynchronous fallback covers errors reported directly to package:test,
    // which bypass FlutterError.onError.
    final screenshot = _screenshotWhenTestFailed ?? await _failureScreenshot();
    final trace = _relevantTrace(failure.stackTrace);
    final frameTrees = _frameTreesOf(treeSnapshot);
    // Usually done the moment the test failed, see [_recordFailureFrame]. This
    // covers the failures that never reached the error handler, as long as
    // their frame is still the current one.
    _recordFrame(frameTrees, screenshot, full: true);

    _currentFrameNumber++;
    _addRawEvent(
      _LazyEvent(
        id: TimelineEventId.random(),
        frameNumber: _currentFrameNumber,
        renderedFrameNumber: renderedFrameCount,
        frameGenerationMicros: _lastFrameGenerationMicros,
        testWorkMicros: _betweenFrames.elapsedMicroseconds,
        frameClockStep: _lastFrameClockStep,
        totalGenerationMicros:
            _frameGenerationMicros - _generationMicrosAtStart,
        totalTestWorkMicros: _testWorkMicros - _testWorkMicrosAtStart,
        details: '${failure.error.toString().trimRight()}\n\n$trace',
        screenshot: screenshot,
        findInitiator: () => _failingLine(trace),
        timestamp: clock.now(),
        // Deliberately not clock.now(), for the reason given in addEvent.
        wallTime: DateTime.now(),
        color: Colors.red,
        treeSnapshot: treeSnapshot,
        frameTrees: frameTrees,
        eventType: const TimelineEventType(
          label: 'Test Failed',
          color: Colors.red,
        ),
      ),
    );
  }

  /// What failed the test, or `null` when nothing did.
  ///
  /// Prefers what [FlutterError.onError] saw, because that is the real
  /// exception with the stack trace pointing at the line that threw it. The
  /// test's own error is the fallback for failures that never went through
  /// Flutter, such as one thrown from a plain `test`.
  AsyncError? _testFailure() {
    final flutterError = _firstFlutterError;
    if (flutterError != null) {
      return AsyncError(
        flutterError.exception,
        flutterError.stack ?? StackTrace.empty,
      );
    }
    return test.errors.firstOrNull;
  }

  /// The widget tree as it stands right now, or `null` when there is none.
  ///
  /// Reaching the tree force-unwraps the root element, which a test that never
  /// pumped a widget does not have.
  WidgetTreeSnapshot? _currentTreeSnapshotOrNull() {
    try {
      return currentWidgetTreeSnapshot();
      // Converted to a value right here, so the stack trace has nothing to add.
      // ignore: avoid_catching_errors
    } on Error {
      return null;
    }
  }

  /// Captures the failing frame before a test's own teardown can replace it.
  Screenshot? _failureScreenshotSync() {
    if (mode == TimelineMode.off || _treeWhenTestFailed == null) {
      return null;
    }
    try {
      return takeScreenshotSync(name: 'test-failure');
    } catch (_) {
      return null;
    }
  }

  /// Copies the render objects of the failing frame before a test's own
  /// teardown can replace it, for the same reason as
  /// [_screenshotWhenTestFailed].
  void _recordFailureFrame() {
    final tree = _treeWhenTestFailed;
    if (mode == TimelineMode.off || tree == null) {
      return;
    }
    _recordFrame(_frameTreesOf(tree), _screenshotWhenTestFailed, full: true);
  }

  /// A teardown-time fallback capture for errors that bypass Flutter's error
  /// handler, or `null` when no screen can be captured.
  Future<Screenshot?> _failureScreenshot() async {
    try {
      return await takeScreenshot(name: 'test-failure', print: false);
      // Converted to a value right here, so the stack trace has nothing to add.
      // ignore: avoid_catching_errors
    } catch (_) {
      return null;
    }
  }

  /// Event handler after the [test] has completed.
  ///
  /// Prints the timeline to console, as link to a html file or plain text
  Future<void> _onPostTest() async {
    _stopMeasuringFrames();
    _stopCapturingFlutterErrors();
    final binding = TestWidgetsFlutterBinding.instance;

    // Rendering the report may load a font, for example the one the screenshot
    // annotations label their highlights with. The engine announces every
    // loaded font on [PaintingBinding.systemFonts], and each text render
    // object on screen, even Flutter's own "Test finished" widget, answers by
    // scheduling a frame callback to lay itself out again.
    //
    // This runs as a tearDown, after the last pump of the test. Nothing would
    // run that callback anymore, and Flutter fails an otherwise passing test
    // in postTest because of the pending callback (since
    // https://github.com/flutter/flutter/pull/193476).
    //
    // Listening for the font change itself, rather than asking the annotators
    // whether they loaded a font, covers every font any part of the report
    // loads, and keeps the timeline unaware of how annotations are drawn.
    var fontsChanged = false;
    void onFontsChanged() {
      fontsChanged = true;
    }

    binding.systemFonts.addListener(onFontsChanged);
    try {
      await _addTestFailureEvent();
      await _renderTimeline();
    } finally {
      binding.systemFonts.removeListener(onFontsChanged);
    }

    if (fontsChanged) {
      // Only the automated binding needs help. The live binding draws frames
      // on its own and the annotation font is never loaded there.
      if (binding is AutomatedTestWidgetsFlutterBinding) {
        // One pump, not pumpAndSettle. The relayout callbacks are one-shot and
        // gone after a single frame. A ticker the test leaked schedules itself
        // again on every frame, so it is still pending afterwards and Flutter
        // keeps reporting it.
        await binding.pump();
      }
    }
    for (final tearDown in _tearDowns.toList()) {
      await tearDown();
      _tearDowns.remove(tearDown);
    }
  }

  Future<void> _renderTimeline() async {
    Future<void> reportOnError() async {
      if (test.state.result.isPassing) {
        _discardPreviousReport();
        return;
      }
      debugPrint('Test failed, generating timeline report');
      if (!kIsWeb) {
        await processPendingScreenshots();
      }
      if (isCI) {
        // best for CI, prints the full timeline and doesn't require archiving the html timeline file
        printToConsole();
      }
      // best for humans
      if (!kIsWeb) {
        await printHTML();
      }
    }

    switch (mode) {
      case TimelineMode.live:
        // during live mode the events are written directly to the console.
        // Finalize with html report
        if (!kIsWeb) {
          await processPendingScreenshots();
          await printHTML();
        }
      case TimelineMode.always:
        debugPrint('Generating timeline report');
        if (!kIsWeb) {
          await processPendingScreenshots();
        }
        if (isCI) {
          // best for CI, prints the full timeline and doesn't require archiving the html timeline file
          printToConsole();
        }
        // best for humans
        if (!kIsWeb) {
          await printHTML();
        }
      // ignore: deprecated_member_use_from_same_package
      case TimelineMode.record:
        await reportOnError();
      case TimelineMode.reportOnError:
        await reportOnError();
      case TimelineMode.off:
        _discardPreviousReport();
    }
  }

  /// Removes the report an earlier run of this test wrote.
  ///
  /// This run has nothing to show, and leaving the old report in place makes
  /// the link printed back then keep working while showing the source and the
  /// events of a run that no longer exists.
  void _discardPreviousReport() {
    if (kIsWeb) {
      return;
    }
    deleteHtmlReport();
  }
}

/// The type of event that occurred during a test.
class TimelineEventType {
  /// The name of the event.
  final String label;

  /// The color of the event currently used as border in the html export but that can change
  final Color? color;

  /// Creates a new timeline event type.
  const TimelineEventType({required this.label, this.color});

  @override
  String toString() {
    return label;
  }
}

/// An event that occurred during a test.
class TimelineEvent {
  /// Creates a new timeline event.
  const TimelineEvent({
    required this.id,
    required this.frameNumber,
    required this.renderedFrameNumber,
    this.frameGenerationMicros,
    required this.testWorkMicros,
    required this.frameClockStep,
    required this.totalGenerationMicros,
    required this.totalTestWorkMicros,
    required this.timestamp,
    required this.wallTime,
    required this.treeSnapshot,
    this.widgetTree = '',
    this.structuredWidgetTree = const {},
    required this.details,
    required this.eventType,
    this.initiator,
    this.screenshot,
    required this.color,
  });

  /// The unique identifier of the event used to update the event later.
  final TimelineEventId id;

  /// The rendered frame this event belongs to.
  ///
  /// Multiple assertions can occur without pumping another frame. Those
  /// events share this number and therefore share one capture in reports.
  ///
  /// It counts the frames events were recorded in, not the frames the test
  /// rendered. See [renderedFrameNumber] for that.
  final int frameNumber;

  /// How many frames the test had rendered when this event was recorded.
  ///
  /// Unlike [frameNumber] this counts every frame, so the distance between two
  /// events says how much rendering happened in between.
  final int renderedFrameNumber;

  /// Real time the framework spent building, laying out and painting the frame
  /// this event was recorded in.
  ///
  /// Measured from `handleBeginFrame` to the end of `handleDrawFrame`, so it is
  /// the cost of the frame itself with none of the test's own work in it.
  ///
  /// `null` when the frame was already under way before spot could measure it,
  /// which is better than reporting a number measured from the wrong place.
  final int? frameGenerationMicros;

  /// Real time the test spent between that frame ending and this event.
  ///
  /// Assertions, whatever the test computes on the way to them, and spot's own
  /// work capturing screenshots and walking the widget tree.
  final int testWorkMicros;

  /// How far the test's clock moved into this event's frame.
  ///
  /// What a `pump(duration)` asked for rather than anything that was spent:
  /// `fakeAsync` holds its clock still during real work, so this is the only
  /// simulated-time figure a single frame has.
  final Duration frameClockStep;

  /// [frameGenerationMicros] summed over the whole test so far, which is what
  /// lets a stretch of unrecorded frames be priced.
  final int totalGenerationMicros;

  /// [testWorkMicros] summed over the whole test so far, for the same reason.
  final int totalTestWorkMicros;

  /// The type of event that occurred.
  final TimelineEventType eventType;

  /// The screenshot taken at the time of the event.
  final Screenshot? screenshot;

  /// The details of the event.
  final String details;

  /// The time at which the event occurred, on the test's clock.
  ///
  /// Widget tests run inside `fakeAsync`, so this is simulated time: it jumps
  /// by whatever a `pump(duration)` was given and stands still during work that
  /// does not await a timer. Use it to reason about what the test asked for.
  /// See [wallTime] for the time that actually passed.
  final DateTime timestamp;

  /// The time at which the event occurred, on the wall clock.
  ///
  /// Real time, unaffected by `fakeAsync`. Use it to reason about how long
  /// something really took, which [timestamp] cannot answer.
  final DateTime wallTime;

  /// The widget tree snapshot at the time of the event.
  final WidgetTreeSnapshot treeSnapshot;

  /// A serializable diagnostic representation of [treeSnapshot].
  ///
  /// The events spot records build it from the captured widgets on first
  /// read, so a test that never shows a report never pays for it.
  final String widgetTree;

  /// Structured widget data and optional screenshot-relative layout bounds.
  ///
  /// The events spot records build it on first read, like [widgetTree]. Only
  /// the bounds and properties of the render objects are copied while the
  /// event's frame is current, because the next frame overwrites them.
  ///
  /// Its `capturedInFull` is `true` when it was built while the frame was
  /// current, as [Timeline.captureNextFrameInFull] does, so mutable objects
  /// the widgets hold show their values of this frame.
  final Map<String, dynamic> structuredWidgetTree;

  /// The frame that initiated the event.
  final Frame? initiator;

  /// The color of the event.
  final Color color;

  @override
  String toString() {
    return 'TimelineEvent{id: $id, frameNumber: $frameNumber, eventType: $eventType, screenshot: $screenshot, details: $details, timestamp: $timestamp, treeSnapshot: $treeSnapshot, initiator: $initiator, color: $color}';
  }
}

/// A [TimelineEvent] that does its expensive work only when it is read.
///
/// It finds the frame that initiated it in its stack trace, and serializes the
/// widget tree, on first read. Parsing the stack trace of every event took a
/// tenth of the CPU of robot tests, and serializing the tree of every event
/// made them several times slower, though only a timeline report reads either.
class _LazyEvent extends TimelineEvent {
  _LazyEvent({
    required super.id,
    required super.frameNumber,
    required super.renderedFrameNumber,
    required super.frameGenerationMicros,
    required super.testWorkMicros,
    required super.frameClockStep,
    required super.totalGenerationMicros,
    required super.totalTestWorkMicros,
    required super.timestamp,
    required super.wallTime,
    required super.treeSnapshot,
    required this.frameTrees,
    required super.details,
    required super.eventType,
    required super.color,
    required Frame? Function() findInitiator,
    super.screenshot,
  }) : _findInitiator = findInitiator;

  /// The trees of this event's frame, shared with the other events in it.
  final _FrameTrees frameTrees;

  final Frame? Function() _findInitiator;

  late final Frame? _initiator = _findInitiator();

  @override
  Frame? get initiator => _initiator;

  @override
  String get widgetTree => frameTrees.widgetTree;

  @override
  Map<String, dynamic> get structuredWidgetTree {
    return frameTrees.structuredTree(screenshot);
  }

  /// This event with the parts [Timeline.updateEvent] may change replaced.
  _LazyEvent copyWith({
    required String details,
    required TimelineEventType eventType,
    required Color color,
    required Screenshot? screenshot,
  }) {
    return _LazyEvent(
      id: id,
      frameNumber: frameNumber,
      renderedFrameNumber: renderedFrameNumber,
      frameGenerationMicros: frameGenerationMicros,
      testWorkMicros: testWorkMicros,
      frameClockStep: frameClockStep,
      totalGenerationMicros: totalGenerationMicros,
      totalTestWorkMicros: totalTestWorkMicros,
      details: details,
      eventType: eventType,
      color: color,
      screenshot: screenshot,
      timestamp: timestamp,
      wallTime: wallTime,
      treeSnapshot: treeSnapshot,
      frameTrees: frameTrees,
      findInitiator: _findInitiator,
    );
  }
}

/// What a report shows of the widget tree of one frame, shared by the events
/// recorded in it.
///
/// Serializing a large tree takes a second, and in
/// [TimelineMode.reportOnError] a passing test never shows it. So both trees
/// are built once a report reads them, from the widgets the snapshot captured,
/// which stay valid long after the frame.
///
/// The render objects do not: the next frame lays them out again. What a
/// report shows of them is copied by [recordRenderObjects] while the frame is
/// current, which is all that a passing test pays for.
class _FrameTrees {
  _FrameTrees(this.snapshot);

  /// The tree of this frame.
  final WidgetTreeSnapshot snapshot;

  /// Full diagnostic properties of the render objects, recorded for the
  /// failing frame and for modes that always write a report.
  Map<RenderObject, List<RenderProperty>>? _renderProperties;

  /// Lightweight layout and runtime fields copied directly from the render
  /// objects during passing frames in [TimelineMode.reportOnError].
  Map<RenderObject, RenderObjectSnapshot>? _renderSnapshots;

  /// Where the render boxes sit in each capture taken of this frame.
  final Map<(RenderObject, Rect), Map<RenderObject, Rect>> _bounds = {};

  final Map<(RenderObject?, Rect?), Map<String, dynamic>> _structuredTrees = {};

  String? _widgetTree;

  /// Whether this frame is described in full while it is current, see
  /// [Timeline.captureNextFrameInFull].
  bool inFull = false;

  /// Records what a report shows of this frame and is gone after it: the
  /// render objects and, when [inFull], what the widgets describe.
  ///
  /// Does nothing once [snapshot] is no longer the current frame. [full]
  /// records full render-object diagnostics even when not [inFull].
  void record(Screenshot? screenshot, {required bool full}) {
    recordRenderObjects(screenshot, full: full || inFull);
    if (!inFull) {
      return;
    }
    // Built while the frame is current, so mutable objects the widgets hold
    // show their values of this frame. Built later, they would not.
    if (!snapshot.isFromThisFrame) {
      return;
    }
    try {
      widgetTree;
      // Also the captures of earlier events, which the report may show for
      // this frame.
      for (final key in {..._bounds.keys, (null, null)}) {
        _structuredTreeOf(key);
      }
      structuredTree(screenshot);
    } catch (error, stackTrace) {
      // Also called from the error handler, where a half laid out tree may not
      // be describable. The report builds it later, which must not fail a test.
      developer.log(
        'Could not describe the widgets of a frame',
        name: 'spot.timeline',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// The tree as text, one widget per line.
  String get widgetTree {
    return _widgetTree ??= snapshot.toWidgetStringDeep();
  }

  /// Copies what a report shows of the render objects, and where they sit in
  /// [screenshot].
  ///
  /// When [full] is `false`, copies only core layout and runtime fields
  /// directly (in the same render-tree walk as bounds for full-screen
  /// captures). When [full] is `true`, records full `debugFillProperties`
  /// diagnostics, upgrading any lightweight snapshot already taken for this
  /// frame.
  ///
  /// Does nothing once [snapshot] is no longer the current frame, because the
  /// render objects describe a later one by then. A frame is often captured
  /// once and asserted on several times, so both are only read once.
  void recordRenderObjects(Screenshot? screenshot, {bool full = false}) {
    if (!snapshot.isFromThisFrame) {
      return;
    }
    try {
      final captureRenderObject = screenshot?.captureRenderObject;
      final capturePaintBounds = screenshot?.capturePaintBounds;
      final captureKey = () {
        if (captureRenderObject == null || capturePaintBounds == null) {
          return null;
        }
        return (captureRenderObject, capturePaintBounds);
      }();

      if (full) {
        if (_renderProperties == null) {
          _renderProperties = snapshot.describeRenderObjects();
          _renderSnapshots = null;
          _structuredTrees.clear();
        }
      } else if (_renderProperties == null && _renderSnapshots == null) {
        final boundsMissing =
            captureKey != null && !_bounds.containsKey(captureKey);
        // The single walk starts at the capture, so it only reaches every
        // render object of the frame when the capture is the root.
        final capturesWholeTree = identical(
          captureRenderObject,
          snapshot.origin.renderObject,
        );
        if (boundsMissing && capturesWholeTree) {
          final captured = snapshot.captureRenderBoundsAndSnapshots(
            captureRenderObject: captureRenderObject!,
            capturePaintBounds: capturePaintBounds!,
          );
          _bounds[captureKey] = captured.bounds;
          _renderSnapshots = captured.snapshots;
          return;
        }
        _renderSnapshots = snapshot.snapshotRenderObjects();
      }

      if (captureKey == null) {
        return;
      }
      _bounds[captureKey] ??= snapshot.boundsInCapture(
        captureRenderObject: captureRenderObject!,
        capturePaintBounds: capturePaintBounds!,
      );
    } catch (error, stackTrace) {
      // A tree that failed in the middle of a layout may not be measurable.
      // The report then misses outlines, which is no reason to fail a test.
      developer.log(
        'Could not record the render objects of a frame',
        name: 'spot.timeline',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// The tree as structured data, with the bounds measured for [screenshot].
  Map<String, dynamic> structuredTree(Screenshot? screenshot) {
    return _structuredTreeOf((
      screenshot?.captureRenderObject,
      screenshot?.capturePaintBounds,
    ));
  }

  Map<String, dynamic> _structuredTreeOf((RenderObject?, Rect?) key) {
    // Whatever was not recorded while the frame was current stays empty. The
    // render objects of a past frame have nothing true left to say.
    // Full diagnostics win over a lightweight snapshot of the same frame.
    Map<RenderObject, RenderObjectSnapshot>? renderSnapshots;
    if (_renderProperties == null) {
      renderSnapshots = _renderSnapshots ?? const {};
    }
    return _structuredTrees[key] ??= {
      ...snapshot.toStructuredData(
        capturePaintBounds: key.$2,
        bounds: _bounds[key] ?? const {},
        renderProperties: _renderProperties,
        renderSnapshots: renderSnapshots,
      ),
      // Built while the frame is current, mutable objects show their values of
      // this frame. The report hints at Timeline.captureNextFrameInFull when
      // false.
      'capturedInFull': snapshot.isFromThisFrame,
    };
  }
}

/// A unique identifier for a [TimelineEvent].
class TimelineEventId {
  /// Creates a fixed id for a [TimelineEvent].
  const TimelineEventId(this.value);

  /// Creates a new unique id for a [TimelineEvent].
  TimelineEventId.random() : value = nanoid();

  /// The actual value of the id.
  final String value;

  @override
  String toString() {
    return value;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimelineEventId &&
          runtimeType == other.runtimeType &&
          value == other.value;

  @override
  int get hashCode => value.hashCode;
}

/// The mode of the [Timeline] and how it should be generated
enum TimelineMode {
  /// The timeline is recording and printing events to the console as they happen.
  /// The timeline is also generated at the end of the test.
  live,

  /// Always prints the timeline at the end of the test
  always,

  /// In case the test fails, the timeline is generated at the end of the test.
  reportOnError,

  /// The timeline is recording but not printing events unless the test fails.
  ///
  /// Deprecated: It's the same as `reportOnError` but the new name is more descriptive.
  @Deprecated('Use reportOnError')
  record,

  /// No events will be recorded, the timeline is not generated after the test
  off,
}

/// Packages that are never the reason a test failed.
const Set<String> _frameworkPackages = {
  'clock',
  'fake_async',
  'flutter',
  'flutter_test',
  'matcher',
  'spot',
  'stack_trace',
  'stream_channel',
  'test_api',
  'test_core',
};

bool _isFrameworkFrame(Frame frame) =>
    frame.isCore || _frameworkPackages.contains(frame.package);

/// The frames of [stackTrace] that belong to the code under test.
///
/// A failure inside Flutter is reached through a dozen frames of gesture
/// arenas, fake async and the test runner, and every async gap repeats them.
/// Dropping them leaves the path through the test and the app, which is the
/// part worth reading. The console still gets the full trace.
///
/// Falls back to the folded stack when the failure happened entirely inside a
/// package and nothing would be left otherwise.
Trace _relevantTrace(StackTrace stackTrace) {
  final full = Chain.forTrace(stackTrace).toTrace();
  final ownFrames = <Frame>[];
  final seen = <String>{};
  for (final frame in full.frames) {
    if (_isFrameworkFrame(frame)) {
      continue;
    }
    if (seen.add(frame.toString())) {
      ownFrames.add(frame);
    }
  }
  if (ownFrames.isEmpty) {
    return full.foldFrames(_isFrameworkFrame, terse: true);
  }
  return Trace(ownFrames);
}

/// Returns the most relevant caller that is part of the user code.
Frame? mostRelevantCaller({Trace? trace, Frame? fallback}) {
  final frames = resolveFrames((trace ?? Trace.current()).frames);

  // SDK frames carry no package either, and the fallback below used to land on
  // one of those whenever no test file matched.
  final nonPackageFrames = frames.where(
    (frame) => frame.package == null && !isSdkFrame(frame),
  );
  final testFileCaller = nonPackageFrames.where(_isInTestFile).lastOrNull;

  final preferredFrame =
      testFileCaller ?? nonPackageFrames.lastOrNull ?? fallback;

  return preferredFrame;
}

bool _isInTestFile(Frame frame) {
  final lib = frame.library;
  return lib.startsWith('test/') && lib.endsWith('_test.dart');
}

/// The line that failed: the innermost frame of a test file in [trace], or
/// the innermost frame at all when none is in one.
///
/// [trace] holds only the code under test, see [_relevantTrace]. Not
/// [mostRelevantCaller], which takes the outermost frame. Across an async gap
/// that is an earlier `await` of the same test, not the line that threw.
Frame? _failingLine(Trace trace) {
  final frames = resolveFrames(trace.frames);
  return frames.where(_isInTestFile).firstOrNull ?? frames.firstOrNull;
}

const Object _undefined = Object();

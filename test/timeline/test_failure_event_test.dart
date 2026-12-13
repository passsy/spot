import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:spot/src/timeline/html/web/timeline_event.dart';

import '../util/run_test_in_process.dart' as process;
import 'printed_timeline.dart';

/// A widget test that fails with a plain `expect`, which spot knows nothing
/// about. Run in its own process, because the point is that it fails.
///
/// [teardown] is registered after the timeline exists, so it runs before
/// spot's own teardown, the way a test's own cleanup does.
String _failingTest({required String failure, String teardown = ''}) {
  return '''
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';

import '${File('test/util/test_app.dart').absolute.uri}';

void main() {
  testWidgets('failing test', (tester) async {
    timeline.mode = TimelineMode.always;
    addTearDown(() async {
      $teardown
    });
    await tester.pumpWidget(
      const TestApp(
        home: ColoredBox(
          color: Color(0xFF4CAF50),
          child: Text('Counter: 3'),
        ),
      ),
    );
    spotText('Counter: 3').existsOnce();
    $failure
  });
}
''';
}

Future<String?> _outputOfFailingTest({
  required String failure,
  String teardown = '',
}) {
  return process.runTestInProcessAndCaptureOutPut(
    shouldFail: true,
    testFileText: () => _failingTest(failure: failure, teardown: teardown),
  );
}

/// The 1-based line [needle] sits on in [source].
///
/// Computed rather than written down, so growing the test template by a line
/// does not silently move what the caller assertions point at.
int _lineOf(String source, String needle) {
  final lines = const LineSplitter().convert(source);
  final index = lines.indexWhere((line) => line.contains(needle));
  expect(index, greaterThan(-1), reason: '"$needle" is not in the test file');
  return index + 1;
}

/// The console block the timeline printed for the failure event.
String _failureEventBlock(String output) {
  final failures = printedEvents(
    output,
  ).where((event) => event.type == 'Test Failed');
  expect(failures, isNotEmpty, reason: 'no Test Failed event in:\n$output');
  return failures.last.lines.join('\n');
}

File _expectLastFailureHasScreenshot() {
  final reportDirectory = Directory('build/timeline/failing-test');
  final eventsFile = File('${reportDirectory.path}/events.json');
  expect(eventsFile.existsSync(), isTrue);

  final events = jsonDecode(eventsFile.readAsStringSync()) as List<dynamic>;
  final lastEvent = events.last as Map<String, dynamic>;
  expect(lastEvent['eventType'], 'Test Failed');
  final screenshotUrl = lastEvent['screenshotUrl'] as String?;
  expect(screenshotUrl, startsWith('./screenshots/frame-'));

  final screenshotFile = File(
    '${reportDirectory.path}/${screenshotUrl!.replaceFirst('./', '')}',
  );
  expect(screenshotFile.existsSync(), isTrue);
  expect(screenshotFile.lengthSync(), greaterThan(0));
  return screenshotFile;
}

/// The widget tree the report shows for the failure event.
TimelineFrameData _lastFailureFrameData() {
  final eventsFile = File('build/timeline/failing-test/events.json');
  final events = jsonDecode(eventsFile.readAsStringSync()) as List<dynamic>;
  final lastEvent = events.last as Map<String, dynamic>;
  expect(lastEvent['eventType'], 'Test Failed');
  return decompressTimelineFrameData(
    lastEvent['compressedFrameData'] as String,
  );
}

/// The first widget of [tree] with a property that reads [value].
Map<String, dynamic> _widgetWithProperty(
  Map<String, dynamic> tree,
  String value,
) {
  final stack = <Map<String, dynamic>>[tree['root'] as Map<String, dynamic>];
  while (stack.isNotEmpty) {
    final node = stack.removeLast();
    final properties = (node['widgetProperties'] as List)
        .cast<Map<String, dynamic>>();
    if (properties.any((it) => it['value'] == value)) {
      return node;
    }
    final children = (node['children'] as List).cast<Map<String, dynamic>>();
    stack.addAll(children.reversed);
  }
  throw StateError('No widget with a property "$value"');
}

void main() {
  test('a failed expect becomes the last event of the timeline', () async {
    const failure = "expect(1, 2, reason: 'the counter never moved');";
    final output = await _outputOfFailingTest(failure: failure);
    if (output == null) {
      return;
    }

    expect(output, contains('Event Type: Test Failed'));
    // The real failure, not the 'Test failed. See exception logs above.'
    // placeholder that the test framework reports in its place.
    expect(output, contains('the counter never moved'));
    expect(output, contains('Expected: <2>'));
    expect(output, contains('Actual: <1>'));
    // The line that failed, so the report can point at it.
    final line = _lineOf(_failingTest(failure: failure), failure);
    expect(output, contains(RegExp('Caller: at .*temp_test\\.dart:$line:')));

    // Last, and only once.
    final events = 'Event Type: '.allMatches(output).length;
    final failures = 'Event Type: Test Failed'.allMatches(output).length;
    expect(failures, 1);
    expect(output.lastIndexOf('Event Type: Test Failed'), greaterThan(0));
    expect(events, greaterThan(failures));
    _expectLastFailureHasScreenshot();
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('a thrown exception becomes the last event of the timeline', () async {
    const failure = "throw StateError('the widget is gone');";
    final output = await _outputOfFailingTest(failure: failure);
    if (output == null) {
      return;
    }

    expect(output, contains('Event Type: Test Failed'));
    expect(output, contains('Bad state: the widget is gone'));
    final line = _lineOf(_failingTest(failure: failure), failure);
    expect(output, contains(RegExp('Caller: at .*temp_test\\.dart:$line:')));
    _expectLastFailureHasScreenshot();
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('an exception the test took is not what failed it', () async {
    const realFailure = "expect(1, 2, reason: 'the counter never moved');";
    const failure = '''
    FlutterError.reportError(
      FlutterErrorDetails(exception: 'expected and taken'),
    );
    expect(tester.takeException(), 'expected and taken');
    $realFailure''';
    final output = await _outputOfFailingTest(failure: failure);
    if (output == null) {
      return;
    }

    final event = _failureEventBlock(output);
    expect(event, contains('the counter never moved'));
    expect(event, isNot(contains('expected and taken')));
    final line = _lineOf(_failingTest(failure: failure), realFailure);
    expect(event, contains(RegExp('Caller: at .*temp_test\\.dart:$line:')));
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('the first exception stays the failure when more follow', () async {
    const failure = '''
    FlutterError.reportError(
      FlutterErrorDetails(exception: 'the real cause'),
    );
    expect(1, 2, reason: 'only fallout');''';
    // All of the output, not just the timeline, for what flutter_test printed.
    final output = await process.runTestInProcessAndCaptureOutPut(
      shouldFail: true,
      testFileText: () => _failingTest(failure: failure),
    );
    if (output == null) {
      return;
    }

    final event = _failureEventBlock(output);
    expect(event, contains('the real cause'));
    expect(event, isNot(contains('only fallout')));
    // flutter_test still holds both, which it only does when the first one
    // was never taken away from it.
    expect(output, contains('Multiple exceptions (2)'));
  }, timeout: const Timeout(Duration(minutes: 2)));

  test(
    'the failure is captured while the failing frame is still on screen',
    () async {
      final output = await _outputOfFailingTest(failure: 'expect(1, 2);');
      if (output == null) {
        return;
      }

      expect(_failureEventBlock(output), contains('Screenshot: file://'));
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'the failing frame stays captured when teardown draws another frame',
    () async {
      // Teardowns run before spot's. The failure capture must already exist by
      // the time this replaces what is on screen.
      final output = await _outputOfFailingTest(
        failure: 'expect(1, 2);',
        teardown: '''
      await tester.pumpWidget(
        const TestApp(
          home: ColoredBox(
            color: Color(0xFFF44336),
            child: Text('torn down'),
          ),
        ),
      );
''',
      );
      if (output == null) {
        return;
      }

      final block = _failureEventBlock(output);
      expect(block, contains('Screenshot: file://'));
      expect(block, contains('Expected: <2>'));
      final screenshotFile = _expectLastFailureHasScreenshot();
      final screenshot = img.decodePng(screenshotFile.readAsBytesSync())!;
      final pixel = screenshot.getPixel(
        screenshot.width ~/ 2,
        screenshot.height ~/ 2,
      );
      expect(
        (pixel.r.toInt(), pixel.g.toInt(), pixel.b.toInt()),
        (76, 175, 80),
        reason:
            'The failure screenshot must be from the green failing frame, '
            'not the red frame pumped by teardown.',
      );

      // The widgets of the failing frame as well, with what only its render
      // objects knew. Teardown has laid them out for another frame since.
      final frame = _lastFailureFrameData();
      expect(frame.widgetTree, contains('Counter: 3'));
      expect(frame.widgetTree, isNot(contains('torn down')));
      final text = _widgetWithProperty(
        frame.structuredWidgetTree,
        '"Counter: 3"',
      );
      expect(text['bounds'], isNotNull);
      final renderProperties = (text['renderProperties'] as List)
          .cast<Map<String, dynamic>>();
      expect(
        renderProperties.map((it) => it['name']),
        containsAll(['size', 'textAlign']),
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}

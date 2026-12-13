import 'package:dartx/dartx.dart';
// material_ui requires Flutter 3.47, spot still supports Flutter 3.22
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot/src/expectation/expectation.dart';
import 'package:spot/src/screenshot/screenshot_annotator.dart';
import 'package:spot/src/spot/props.dart'
    show
        PropReadFailure,
        describeMatch,
        readElementProp,
        readRenderObjectProp,
        readStateProp,
        readWidgetProp;
import 'package:spot/src/spot/widget_location.dart';

/// A representation of a single [Widget] found by a [WidgetSnapshot]
/// with direct access to its [element] and the original [selector].
///
/// Provides access to the underlying [Element], [WidgetSelector], and the
/// widget instance itself for more detailed assertions and manipulations.
///
/// For [WidgetSnapshot] with multiple matched widgets, use [MultiWidgetMatcher].
abstract class WidgetMatcher<W extends Widget> {
  /// The [Element] associated with the matched widget.
  Element get element;

  /// The [WidgetSelector] that was used to find this widget.
  WidgetSelector<W> get selector;

  /// The actual widget instance of type [W] that was matched.
  W get widget;

  /// Factory constructor to create a [WidgetMatcher] from an [Element] and a
  /// [WidgetSelector].
  factory WidgetMatcher({
    required Element element,
    required WidgetSelector<W> selector,
  }) = _WidgetMatcherImpl;

  /// Factory constructor to create a [WidgetMatcher] from a [WidgetSnapshot].
  factory WidgetMatcher.fromSnapshot(WidgetSnapshot<W> snapshot) =
      _WidgetMatcherFromSnapshot;
}

class _WidgetMatcherImpl<W extends Widget> implements WidgetMatcher<W> {
  _WidgetMatcherImpl({required this.element, required this.selector})
    : widget = selector.mapElementToWidget(element);

  @override
  final Element element;

  @override
  final WidgetSelector<W> selector;

  /// Captured when this matcher was created, like the widgets a
  /// [WidgetSnapshot] holds, so everything the matcher reports describes one
  /// point in time.
  @override
  final W widget;
}

class _WidgetMatcherFromSnapshot<W extends Widget> implements WidgetMatcher<W> {
  _WidgetMatcherFromSnapshot(this.snapshot);

  final WidgetSnapshot<W> snapshot;

  @override
  W get widget => snapshot.discoveredWidgets.first;

  @override
  Element get element => snapshot.discovered.first.element;

  @override
  WidgetSelector<W> get selector => snapshot.selector;
}

/// Extension on [WidgetMatcher]`<W>` providing additional matchers for
/// widgets of type [W].
///
/// These matchers facilitate more specific assertions on widget properties,
/// element properties, and render object properties.
extension WidgetMatcherExtensions<W extends Widget> on WidgetMatcher<W> {
  /// The [prop] of the matched widget.
  ///
  /// A throwing getter fails with a [TestFailure] that names the prop and
  /// keeps the getter's stack trace.
  ///
  /// ```dart
  /// final message = spot<Tooltip>().existsOnce().getWidgetProp(
  ///   widgetProp('message', (Tooltip widget) => widget.message),
  /// );
  /// ```
  T getWidgetProp<T>(NamedWidgetProp<W, T> prop) {
    return readWidgetProp(selector, element, prop);
  }

  /// Asserts that the [prop] of the matched widget meets [match].
  ///
  /// ```dart
  /// spot<Checkbox>().existsOnce().hasWidgetProp(
  ///   prop: widgetProp('value', (Checkbox widget) => widget.value),
  ///   match: (it) => it.isTrue(),
  /// );
  /// ```
  WidgetMatcher<W> hasWidgetProp<T>({
    required NamedWidgetProp<W, T?> prop,
    required MatchProp<T> match,
  }) {
    return _hasPropOf(
      "with prop '${prop.name}'",
      () => readWidgetProp(selector, element, prop),
      match,
    );
  }

  /// The [prop] of the matched widget's [Element].
  ///
  /// A throwing getter fails with a [TestFailure] that names the prop and
  /// keeps the getter's stack trace.
  T getElementProp<T>(NamedElementProp<T> prop) {
    return readElementProp(element, prop);
  }

  /// Asserts that the [prop] of the matched widget's [Element] meets [match].
  ///
  /// Use it for values the widget doesn't hold, like inherited widgets or the
  /// widgets it builds.
  WidgetMatcher<W> hasElementProp<T>({
    required NamedElementProp<T?> prop,
    required MatchProp<T> match,
  }) {
    return _hasPropOf(
      "with element prop '${prop.name}'",
      () => readElementProp(element, prop),
      match,
    );
  }

  /// The [prop] of the matched widget's [State].
  ///
  /// Throws a [TestFailure] when the widget has no [State] of type [S], or
  /// when the getter throws.
  T getStateProp<S extends State, T>(NamedStateProp<S, T> prop) {
    return readStateProp(element, prop);
  }

  /// Asserts that the [prop] of the matched widget's [State] meets [match].
  ///
  /// Fails when the widget has no [State] of type [S].
  ///
  /// ```dart
  /// spot<Counter>().existsOnce().hasStateProp(
  ///   prop: stateProp('count', (_CounterState state) => state.count),
  ///   match: (it) => it.equals(3),
  /// );
  /// ```
  WidgetMatcher<W> hasStateProp<S extends State, T>({
    required NamedStateProp<S, T?> prop,
    required MatchProp<T> match,
  }) {
    return _hasPropOf(
      "with state prop '${prop.name}'",
      () => readStateProp(element, prop),
      match,
    );
  }

  /// The [prop] of the matched widget's [RenderObject].
  ///
  /// The render object is [Element.renderObject]: the widget's own, or for a
  /// widget that doesn't render itself the nearest one below it.
  /// Throws a [TestFailure] when it is no [R], or when the getter throws.
  T getRenderObjectProp<R extends RenderObject, T>(
    NamedRenderObjectProp<R, T> prop,
  ) {
    return readRenderObjectProp(element, prop);
  }

  /// Asserts that the [prop] of the matched widget's [RenderObject] meets
  /// [match].
  ///
  /// The render object is [Element.renderObject]: the widget's own, or for a
  /// widget that doesn't render itself the nearest one below it.
  /// Fails when it is no [R].
  ///
  /// ```dart
  /// spot<SizedBox>().existsOnce().hasRenderObjectProp(
  ///   prop: renderObjectProp('size', (RenderBox box) => box.size),
  ///   match: (it) => it.equals(const Size(48, 48)),
  /// );
  /// ```
  WidgetMatcher<W> hasRenderObjectProp<R extends RenderObject, T>({
    required NamedRenderObjectProp<R, T?> prop,
    required MatchProp<T> match,
  }) {
    return _hasPropOf(
      "with render object prop '${prop.name}'",
      () => readRenderObjectProp(element, prop),
      match,
    );
  }

  WidgetMatcher<W> _hasPropOf<T>(
    String label,
    T? Function() read,
    MatchProp<T> match,
  ) {
    assertMatch(
      element: element,
      widgetName: '$W',
      label: label,
      read: read,
      match: match,
    );
    return this;
  }
}

/// A representation of multiple [Widget]s found by a [WidgetSnapshot]
///
/// This class is used to handle multiple widgets that have been matched
/// by a [WidgetSnapshot], allowing for further assertions or operations
/// on each matched widget.
///
/// To match individual widgets use [WidgetMatcher]
class MultiWidgetMatcher<W extends Widget> {
  /// Constructs a [MultiWidgetMatcher] from a [WidgetSnapshot].
  ///
  /// This constructor takes a snapshot of matched widgets and creates a matcher
  /// for handling multiple widgets.
  const MultiWidgetMatcher.fromSnapshot(WidgetSnapshot<W> snapshot)
    : _snapshot = snapshot;

  /// The snapshot of widgets that this matcher is based on.
  ///
  /// [snapshot] contains the result of a widget selection process,
  /// encapsulating information about the widgets that matched the selector's criteria.
  final WidgetSnapshot<W> _snapshot;

  /// The actual widget instances of type [W] that were matched
  List<Widget> get widgets => _snapshot.discoveredWidgets;

  /// All [Element] associated with the matched widgets
  List<Element> get elements =>
      _snapshot.discovered.map((e) => e.element).toList();

  /// The [WidgetSelector] that was used to find this widget
  WidgetSelector<W> get selector => _snapshot.selector;

  /// Gets a list of [WidgetMatcher]s for each widget discovered in the
  /// snapshot.
  ///
  /// This list allows for individual assertions or operations on each matched
  /// widget. The items in the list are immutable to ensure consistent state.
  List<WidgetMatcher<W>> get discovered {
    final items = _snapshot.discovered.mapIndexed((index, element) {
      return WidgetMatcher(
        selector: _snapshot.selector.atIndex(index),
        element: element.element,
      );
    });
    return List.unmodifiable(items);
  }
}

/// Extension on [MultiWidgetMatcher]`<W>` providing matchers for assertions
/// on multiple widgets.
///
/// These matchers allow performing assertions on each widget in the set of
/// matched widgets.
extension MultiWidgetMatcherExtensions<W extends Widget>
    on MultiWidgetMatcher<W> {
  /// Asserts that at least one of the matched widgets
  /// fulfills the provided [matcher].
  ///
  /// If none of the matched widgets fulfill the [matcher],
  /// a [TestFailure] is thrown. This method is useful for cases when at least
  /// one widget is expected to meet a certain condition.
  MultiWidgetMatcher<W> any(void Function(WidgetMatcher<W>) matcher) {
    TestAsyncUtils.guardSync();
    if (discovered.isEmpty) {
      throw Exception('Expected at least one match for $this, but found none');
    }

    late String matcherDescription;
    final found = discovered.any((wm) {
      try {
        matcher(wm);
        return true;
      } catch (e) {
        matcherDescription = e is PropertyCheckFailure
            ? e.matcherDescription
            : e.toString();
        return false;
      }
    });

    if (found) {
      return this;
    }
    throw TestFailure(
      "Expected that at least one candidate fulfills matcher '$matcherDescription', but none did.",
    );
  }

  /// Asserts that all widgets in the matched set fulfill the provided [matcher].
  ///
  /// Applies [matcher] to each widget. If any fail, throws a [TestFailure]
  /// with details of the mismatches.
  MultiWidgetMatcher<W> all(void Function(WidgetMatcher<W>) matcher) {
    TestAsyncUtils.guardSync();
    if (discovered.isEmpty) {
      final message = 'Expected at least one match for $this, but found none';
      if (timeline.mode != TimelineMode.off) {
        final screenshot = timeline.takeScreenshotSync();
        timeline.addEvent(
          eventType: 'Assertion Failed',
          details: message,
          screenshot: screenshot,
          color: Colors.red,
        );
      }
      throw Exception(message);
    }

    late String matcherDescription;
    final missMatches = discovered.whereNot((wm) {
      try {
        matcher(wm);
        return true;
      } catch (e) {
        matcherDescription = e is PropertyCheckFailure
            ? e.matcherDescription
            : e.toString();
        return false;
      }
    }).toList();

    if (missMatches.isEmpty) {
      if (timeline.mode != TimelineMode.off) {
        final screenshot = timeline.takeScreenshotSync();
        timeline.addEvent(
          eventType: 'Assertion',
          details: 'All candidates $discovered match',
          screenshot: screenshot,
          color: Colors.grey,
        );
      }
      return this;
    }

    final failMessage =
        "Expected that all candidates fulfill matcher '$matcherDescription', but only ${discovered.length - missMatches.length} of ${discovered.length} did.\n"
        'Mismatches: ${missMatches.map((e) => e.element.toStringDeep()).join(', ')}';
    if (timeline.mode != TimelineMode.off) {
      final screenshot = timeline.takeScreenshotSync();
      timeline.addEvent(
        eventType: 'Assertion',
        details: failMessage,
        screenshot: screenshot,
        color: Colors.red,
      );
    }
    throw TestFailure(failMessage);
  }
}

/// Throws a [PropertyCheckFailure] unless the value [read] returns meets
/// [match].
///
/// [label] names the value, e.g. `with prop 'width'`. A [PropReadFailure] of
/// [read] fails the check with what was found instead.
void assertMatch<T>({
  required Element element,
  required String widgetName,
  required String label,
  required T? Function() read,
  required MatchProp<T> match,
}) {
  final T? value;
  try {
    value = read();
  } on PropReadFailure catch (e, stackTrace) {
    final expected = describeMatch(label, match);
    _addAssertionToTimeline(() => '$widgetName $expected', e.actual, element);
    _throwPropertyCheckFailure(
      widgetName,
      expected,
      e.actual,
      e.cause == null ? null : stackTrace,
    );
  }
  final failure = checkCondition(value, match);
  if (failure != null) {
    final failed = failure.clause.isEmpty
        ? label
        : '$label that: ${failure.clause}';
    _addAssertionToTimeline(
      () => '$widgetName $failed',
      failure.actual,
      element,
    );
    _throwPropertyCheckFailure(
      widgetName,
      failed,
      failure.actual,
      failure.stackTrace,
    );
  }
  // described only for the timeline, so a passing condition runs once
  _addAssertionToTimeline(
    () => '$widgetName ${describeMatch(label, match)}',
    null,
    element,
  );
}

Never _throwPropertyCheckFailure(
  String widgetName,
  String expected,
  String actual,
  StackTrace? stackTrace,
) {
  final failure = PropertyCheckFailure(
    'Failed to match widget: $widgetName $expected, actual: $actual',
    matcherDescription: expected.removePrefix('with '),
  );
  if (stackTrace == null) {
    throw failure;
  }
  // point the failure at the code that threw, not at spot
  Error.throwWithStackTrace(failure, stackTrace);
}

void _addAssertionToTimeline(
  String Function() expected,
  String? actual,
  Element element,
) {
  if (timeline.mode == TimelineMode.off) {
    return;
  }
  final detailsSb = StringBuffer();
  detailsSb.writeln('Expected: ${expected()}');
  detailsSb.writeln('Widget: $element');
  detailsSb.writeln(
    'Widget location: at ${element.debugWidgetLocation?.file.path}',
  );
  if (actual != null) {
    detailsSb.writeln('Actual: $actual');
  }
  final screenshot = timeline.takeScreenshotSync(
    annotators: [HighlightAnnotator.element(element)],
  );
  timeline.addEvent(
    eventType: 'Assertion',
    details: detailsSb.toString(),
    screenshot: screenshot,
    color: actual == null ? Colors.grey : Colors.red,
  );
}

/// Represents a failure in a property check within widget testing.
///
/// This exception is thrown when a property of a widget does not meet
/// the expected criteria defined in a matcher.
class PropertyCheckFailure extends TestFailure {
  /// Constructs a [PropertyCheckFailure] with a custom message and
  /// a description of the matcher that caused the failure.
  PropertyCheckFailure(super.message, {required this.matcherDescription});

  /// Description of the matcher that led to this failure.
  final String matcherDescription;
}

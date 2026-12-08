import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meta/meta.dart';
import 'package:spot/src/checks/checks_nullability.dart';
import 'package:spot/src/spot/diagnostic_props.dart';
import 'package:spot/src/spot/filters/predicate_filter.dart';
import 'package:spot/src/spot/selectors.dart';
import 'package:spot/src/spot/widget_selector.dart';

/// Filters a [WidgetSelector] by the props of its widgets, elements, states
/// and render objects, with the same checks conditions the matchers of
/// [WidgetMatcherExtensions] use.
///
/// | Layer | Prop | Selector | Matcher |
/// |---|---|---|---|
/// | Widget | [widgetProp] | [withWidgetProp] | [WidgetMatcherExtensions.hasWidgetProp] |
/// | Element | [elementProp] | [withElementProp] | [WidgetMatcherExtensions.hasElementProp] |
/// | State | [stateProp] | [withStateProp] | [WidgetMatcherExtensions.hasStateProp] |
/// | RenderObject | [renderObjectProp] | [withRenderObjectProp] | [WidgetMatcherExtensions.hasRenderObjectProp] |
///
/// A widget whose state or render object is not of the prop's type does not
/// match, neither does one whose prop getter throws.
extension WidgetSelectorProp<W extends Widget> on WidgetSelector<W> {
  /// Finds the widgets whose [prop] meets the [match] condition.
  ///
  /// A `null` value only passes a condition that accepts it, like `isNull()`.
  ///
  /// #### Example usage:
  /// ```dart
  /// final maxLines = widgetProp('maxLines', (Text widget) => widget.maxLines);
  /// spot<Text>()
  ///     .withWidgetProp(prop: maxLines, match: (it) => it.isGreaterThan(2))
  ///     .existsOnce();
  /// ```
  @useResult
  WidgetSelector<W> withWidgetProp<T>({
    required NamedWidgetProp<W, T?> prop,
    required MatchProp<T> match,
  }) {
    return _withPropOf(
      "with prop '${prop.name}'",
      (element) => readWidgetProp(this, element, prop),
      match,
    );
  }

  /// Finds the widgets whose element [prop] meets the [match] condition.
  ///
  /// Use it for values the widget doesn't hold, like inherited widgets or the
  /// widgets it builds.
  ///
  /// #### Example usage:
  /// ```dart
  /// final depth = elementProp('depth', (element) => element.depth);
  /// spot<Text>()
  ///     .withElementProp(prop: depth, match: (it) => it.isLessThan(20))
  ///     .existsOnce();
  /// ```
  @useResult
  WidgetSelector<W> withElementProp<T>({
    required NamedElementProp<T?> prop,
    required MatchProp<T> match,
  }) {
    return _withPropOf(
      "with element prop '${prop.name}'",
      (element) => readElementProp(element, prop),
      match,
    );
  }

  /// Finds the widgets whose [State] [prop] meets the [match] condition.
  ///
  /// A widget without a [State] of type [S] does not match.
  ///
  /// #### Example usage:
  /// ```dart
  /// final count = stateProp('count', (_CounterState state) => state.count);
  /// spot<Counter>()
  ///     .withStateProp(prop: count, match: (it) => it.equals(3))
  ///     .existsOnce();
  /// ```
  @useResult
  WidgetSelector<W> withStateProp<S extends State, T>({
    required NamedStateProp<S, T?> prop,
    required MatchProp<T> match,
  }) {
    return _withPropOf(
      "with state prop '${prop.name}'",
      (element) => readStateProp(element, prop),
      match,
    );
  }

  /// Finds the widgets whose [RenderObject] [prop] meets the [match]
  /// condition.
  ///
  /// The render object is [Element.renderObject]: the widget's own, or for a
  /// widget that doesn't render itself, like most [StatelessWidget]s, the
  /// nearest one below it. A widget without a render object of type [R] does
  /// not match.
  ///
  /// #### Example usage:
  /// ```dart
  /// final size = renderObjectProp('size', (RenderBox box) => box.size);
  /// spot<SizedBox>()
  ///     .withRenderObjectProp(prop: size, match: (it) => it.equals(Size(48, 48)))
  ///     .existsOnce();
  /// ```
  @useResult
  WidgetSelector<W> withRenderObjectProp<R extends RenderObject, T>({
    required NamedRenderObjectProp<R, T?> prop,
    required MatchProp<T> match,
  }) {
    return _withPropOf(
      "with render object prop '${prop.name}'",
      (element) => readRenderObjectProp(element, prop),
      match,
    );
  }

  WidgetSelector<W> _withPropOf<T>(
    String label,
    T? Function(Element element) read,
    MatchProp<T> match,
  ) {
    void condition(Subject<Element> subject) {
      final value = subject.context.nest<T?>(
        () => [label],
        (element) => extractProp(() => read(element)),
      );
      matchProp(match, value);
    }

    final name = describe(condition).map((it) => it.trim()).join(' ');
    return whereElement((element) {
      return softCheckHideNull(element, condition) == null;
    }, description: name);
  }
}

/// Reads the props of the single widget a [WidgetSelector] finds.
///
/// Prefer the readers on [WidgetMatcher], they don't hide the assertion that
/// the widget exists once: `spot<X>().existsOnce().getWidgetProp(prop)`.
extension PropGetter<W extends Widget> on WidgetSelector<W> {
  /// Asserts that the selector finds one widget and returns its [prop].
  @Deprecated('Use existsOnce().getWidgetProp()')
  T getWidgetProp<T>(NamedWidgetProp<W, T> prop) {
    return readWidgetProp(this, existsOnce().element, prop);
  }

  /// Asserts that the selector finds one widget and returns the [prop] of its
  /// [State].
  @Deprecated('Use existsOnce().getStateProp()')
  T getStateProp<S extends State, T>(NamedStateProp<S, T> prop) {
    return readStateProp(existsOnce().element, prop);
  }

  /// Asserts that the selector finds one widget and returns the [prop] of its
  /// element.
  @Deprecated('Use existsOnce().getElementProp()')
  T getElementProp<T>(NamedElementProp<T> prop) {
    return readElementProp(existsOnce().element, prop);
  }

  /// Asserts that the selector finds one widget and returns the [prop] of its
  /// render object.
  @Deprecated('Use existsOnce().getRenderObjectProp()')
  T getRenderObjectProp<R extends RenderObject, T>(
    NamedRenderObjectProp<R, T> prop,
  ) {
    return readRenderObjectProp(existsOnce().element, prop);
  }

  /// Asserts that the selector finds one widget and returns its diagnostic
  /// property [propName].
  T getDiagnosticProp<T>(String propName) {
    final matcher = existsOnce();
    return matcher.getDiagnosticProp<T>(propName);
  }
}

/// Filters by props with a plain `bool` predicate.
///
/// Superseded by [WidgetSelectorProp], whose `with*Prop` methods take a checks
/// condition and describe it in the failure message.
extension PropSelectorQueries<W extends Widget> on ChainableSelectors<W> {
  /// Filters by a widget [prop] with a `bool` predicate.
  @Deprecated('Use withWidgetProp(prop: prop, match: (it) => ...)')
  @useResult
  WidgetSelector<W> whereWidgetProp<T>(
    NamedWidgetProp<W, T> prop,
    bool Function(T value) match,
  ) {
    return self!.addStage(
      PredicateFilter(
        predicate: (Element element) {
          final widget = self!.mapElementToWidget(element);
          final value = prop.get(widget);
          return match(value);
        },
        description: prop.name,
      ),
    );
  }

  /// Filters by an element [prop] with a `bool` predicate.
  @Deprecated('Use withElementProp(prop: prop, match: (it) => ...)')
  @useResult
  WidgetSelector<W> whereElementProp<T>(
    NamedElementProp<T> prop,
    bool Function(T value) match,
  ) {
    return self!.addStage(
      PredicateFilter(
        predicate: (Element element) {
          final value = prop.get(element);
          return match(value);
        },
        description: prop.name,
      ),
    );
  }

  /// Filters by a render object [prop] with a `bool` predicate.
  @Deprecated('Use withRenderObjectProp(prop: prop, match: (it) => ...)')
  @useResult
  WidgetSelector<W> whereRenderObjectProp<R extends RenderObject, T>(
    NamedRenderObjectProp<R, T> prop,
    bool Function(T value) match,
  ) {
    return self!.addStage(
      PredicateFilter(
        predicate: (Element element) {
          final renderObject = element.renderObject;
          if (renderObject is R) {
            final value = prop.get(renderObject);
            return match(value);
          }
          return false;
        },
        description: prop.name,
      ),
    );
  }
}

/// A Function that fires checks against [T] using the [Subject] API
///
/// The [Subject] keeps the error states and is further processed
typedef MatchProp<T> = void Function(Subject<T>);

/// Extension on [MatchProp<T>] to handle nullable types.
///
/// Provides methods to convert a matcher of nullable types to a matcher of
/// non-nullable types, ensuring nullability is appropriately handled in
/// matchers.
extension MatchPropNullable<T> on MatchProp<T> {
  /// Converts a [MatchProp<T>] to [MatchProp<T?>], hiding its nullability.
  MatchProp<T?> hideNullability() {
    return (Subject<T?> subject) {
      this.call(subject.hideNullability());
    };
  }
}

/// Extension on [MatchProp<T?>] to handle non-nullable types.
///
/// Provides methods to convert a matcher of non-nullable types to a matcher of
/// nullable types, ensuring nullability is appropriately handled in matchers.
extension MatchPropNonNullable<T> on MatchProp<T?> {
  /// Converts a [MatchProp<T?>] to [MatchProp<T>], revealing its nullability.
  MatchProp<T> revealNullability() {
    return (Subject<T> subject) {
      this.call(subject.revealNullability());
    };
  }
}

/// A property of a widget [W] with a [name], read with [get].
///
/// Select with [WidgetSelectorProp.withWidgetProp], assert with
/// [WidgetMatcherExtensions.hasWidgetProp], read with
/// [WidgetMatcherExtensions.getWidgetProp].
NamedWidgetProp<W, T> widgetProp<W extends Widget, T>(
  String name,
  T Function(W widget) get,
) {
  return NamedWidgetProp._(name: name, get: get);
}

/// A property of a widget [W]. Create it with [widgetProp].
class NamedWidgetProp<W extends Widget, T> {
  /// The name of the property, shown in failure messages.
  final String name;

  /// Reads the property from a widget.
  final T Function(W widget) get;

  NamedWidgetProp._({required this.name, required this.get});
}

/// A property of the [Element] of a widget with a [name], read with [get].
///
/// Select with [WidgetSelectorProp.withElementProp], assert with
/// [WidgetMatcherExtensions.hasElementProp], read with
/// [WidgetMatcherExtensions.getElementProp].
NamedElementProp<T> elementProp<T>(
  String name,
  T Function(Element element) get,
) {
  return NamedElementProp._(name: name, get: get);
}

/// A property of an [Element]. Create it with [elementProp].
class NamedElementProp<T> {
  /// The name of the property, shown in failure messages.
  final String name;

  /// Reads the property from an element.
  final T Function(Element element) get;

  NamedElementProp._({required this.name, required this.get});
}

/// A property of the [State] [S] of a widget with a [name], read with [get].
///
/// Select with [WidgetSelectorProp.withStateProp], assert with
/// [WidgetMatcherExtensions.hasStateProp], read with
/// [WidgetMatcherExtensions.getStateProp].
NamedStateProp<S, T> stateProp<S extends State, T>(
  String name,
  T Function(S state) get,
) {
  return NamedStateProp._(name: name, get: get);
}

/// A property of a [State] [S]. Create it with [stateProp].
class NamedStateProp<S extends State, T> {
  /// The name of the property, shown in failure messages.
  final String name;

  /// Reads the property from a state.
  final T Function(S state) get;

  NamedStateProp._({required this.name, required this.get});
}

/// A property of the [RenderObject] [R] of a widget with a [name], read with
/// [get].
///
/// The render object is [Element.renderObject]: the widget's own, or for a
/// widget that doesn't render itself the nearest one below it.
///
/// Select with [WidgetSelectorProp.withRenderObjectProp], assert with
/// [WidgetMatcherExtensions.hasRenderObjectProp], read with
/// [WidgetMatcherExtensions.getRenderObjectProp].
NamedRenderObjectProp<R, T> renderObjectProp<R extends RenderObject, T>(
  String name,
  T Function(R renderObject) get,
) {
  return NamedRenderObjectProp._(name: name, get: get);
}

/// A property of a [RenderObject] [R]. Create it with [renderObjectProp].
class NamedRenderObjectProp<R extends RenderObject, T> {
  /// The name of the property, shown in failure messages.
  final String name;

  /// Reads the property from a render object.
  final T Function(R renderObject) get;

  NamedRenderObjectProp._({required this.name, required this.get});
}

// The readers below are shared by the selectors here and the matchers in
// widget_matcher.dart, so all of them fail the same way when a layer doesn't
// fit. spot.dart doesn't export them.

/// The value of [prop] on the widget of [element], mapped by [selector] like
/// every other widget access (e.g. `AnyText`).
T readWidgetProp<W extends Widget, T>(
  WidgetSelector<W> selector,
  Element element,
  NamedWidgetProp<W, T> prop,
) {
  return _guard(
    prop.name,
    () => prop.get(selector.mapElementToWidget(element)),
  );
}

/// The value of [prop] on [element].
T readElementProp<T>(Element element, NamedElementProp<T> prop) {
  return _guard(prop.name, () => prop.get(element));
}

/// The value of [prop] on the [State] of [element].
///
/// Throws a [PropReadFailure] when the element has no [State] or one of
/// another type than [S].
T readStateProp<S extends State, T>(
  Element element,
  NamedStateProp<S, T> prop,
) {
  if (element is! StatefulElement) {
    throw PropReadFailure(
      'a ${element.widget.runtimeType} without State, not a $S',
    );
  }
  final state = element.state;
  if (state is! S) {
    throw PropReadFailure('a ${state.runtimeType}, not a $S');
  }
  return _guard(prop.name, () => prop.get(state));
}

/// The value of [prop] on the [RenderObject] of [element].
///
/// That is [Element.renderObject], the element's own render object or, for
/// widgets that don't render themselves, the nearest one below.
/// Throws a [PropReadFailure] when it is no [R].
T readRenderObjectProp<R extends RenderObject, T>(
  Element element,
  NamedRenderObjectProp<R, T> prop,
) {
  final renderObject = element.renderObject;
  if (renderObject == null) {
    throw PropReadFailure('no RenderObject, not a $R');
  }
  if (renderObject is! R) {
    throw PropReadFailure('a ${renderObject.runtimeType}, not a $R');
  }
  return _guard(prop.name, () => prop.get(renderObject));
}

/// Applies [match] to [value]. A non-nullable [T] rejects `null` unless the
/// condition is `isNull()`, a nullable [T] hands `null` to [match].
void matchProp<T>(MatchProp<T> match, Subject<T?> value) {
  if (null is T) {
    match(value as Subject<T>);
  } else {
    match.hideNullability()(value);
  }
}

/// Runs [read] for a condition: a [PropReadFailure] or a throwing getter
/// rejects the value instead of escaping the check.
Extracted<T> extractProp<T>(T Function() read) {
  try {
    return Extracted.value(read());
  } on PropReadFailure catch (e) {
    return Extracted.rejection(actual: [e.actual]);
  }
}

T _guard<T>(String name, T Function() read) {
  try {
    return read();
  } on PropReadFailure {
    rethrow;
  } catch (e, stackTrace) {
    Error.throwWithStackTrace(
      PropReadFailure("prop '$name' threw $e"),
      stackTrace,
    );
  }
}

/// A prop could not be read, because its layer doesn't fit the widget or its
/// getter threw.
class PropReadFailure extends TestFailure {
  /// Creates a failure describing what was found instead.
  PropReadFailure(this.actual)
    : super('Could not read the prop, found $actual');

  /// What was found instead of a readable prop.
  final String actual;
}

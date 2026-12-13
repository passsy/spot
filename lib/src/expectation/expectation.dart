import 'package:meta/meta.dart';

/// The value a condition checks, like `it` in `(it) => it.equals(3)`.
///
/// Conditions are extension methods on [Expectation], such as
/// [ObjectExpectation.equals], [NumExpectation.isGreaterThan] or
/// [StringExpectation.startsWith]. Several of them can be cascaded, all of
/// them have to pass:
///
/// ```dart
/// spot<Text>().existsOnce().hasWidgetProp(
///   prop: widgetProp('maxLines', (Text w) => w.maxLines),
///   match: (it) => it
///     ..isGreaterThan(1)
///     ..isLessThan(5),
/// );
/// ```
///
/// `null` is a value like any other, so there is no need to check for `null`
/// first. Conditions that compare with a given value accept `null` too
/// ([ObjectExpectation.equals], [ObjectExpectation.identicalTo],
/// [ObjectExpectation.deepEquals]), [ObjectExpectation.isNull] and
/// `isA<String?>()` accept it, and [satisfies] hands it to its test for a
/// nullable [T]. Every other condition fails on it with `actual: <null>`.
///
/// Conditions run synchronously, an `async` condition throws an
/// [ArgumentError] instead of passing before it ran.
///
/// Write a reusable condition as an extension:
///
/// ```dart
/// extension on Expectation<TextStyle?> {
///   void hasFontSize(double size) {
///     has((style) => style.fontSize, 'fontSize').equals(size);
///   }
/// }
/// ```
final class Expectation<T> {
  Expectation._(this._run, this._label, this._value) : _alive = true;

  Expectation._dead(this._run, this._label) : _value = null, _alive = false;

  final _Run _run;

  /// Prefix of every clause, names the value for nested expectations.
  final String _label;

  /// Only valid when [_alive].
  final Object? _value;

  /// Whether [_value] exists. It doesn't when only describing the condition,
  /// or when the parent value was `null` or of another type.
  final bool _alive;

  /// Checks [test] against the value.
  ///
  /// [description] completes "expected a value that ...", e.g. `is even`.
  /// [test] receives the value as is, including `null` for a nullable [T].
  ///
  /// ```dart
  /// spot<Counter>().existsOnce().hasWidgetProp(
  ///   prop: widgetProp('count', (Counter w) => w.count),
  ///   match: (it) => it.satisfies('is even', (count) => count.isEven),
  /// );
  /// ```
  void satisfies(String description, bool Function(T value) test) {
    _check(() => description, () {
      final value = _value;
      // null where T is non-nullable: the prop had no value
      if (value is! T) {
        return false;
      }
      return test(value);
    });
  }

  void _check(String Function() description, bool Function() test) {
    if (!_run.evaluating) {
      _run.clauses.add('$_label${description()}');
      return;
    }
    if (!_alive || _run.failure != null) {
      return;
    }
    final bool passed;
    try {
      passed = test();
    } catch (e, stackTrace) {
      _run.failure = ExpectationFailure._(
        '$_label${description()}',
        '$e',
        stackTrace,
      );
      return;
    }
    if (!passed) {
      _run.failure = ExpectationFailure._(
        '$_label${description()}',
        literal(_value),
      );
    }
  }

  /// Records [clause] as failed with [actual]. Only call it while
  /// [_evaluates].
  void _fail(String clause, String actual, [StackTrace? stackTrace]) {
    _run.failure = ExpectationFailure._('$_label$clause', actual, stackTrace);
  }

  /// Like [_check], but a `null` value fails without calling [test].
  void _checkValue<V extends Object>(
    String Function() description,
    bool Function(V value) test,
  ) {
    _check(description, () {
      final value = _value;
      if (value is! V) {
        return false;
      }
      return test(value);
    });
  }

  bool get _evaluates => _run.evaluating && _alive && _run.failure == null;
}

/// Conditions for every value.
extension ObjectExpectation<T> on Expectation<T> {
  /// The value is `==` to [expected].
  void equals(T? expected) {
    _check(() => 'equals ${literal(expected)}', () => _value == expected);
  }

  /// The value is `null`.
  void isNull() {
    _check(() => 'is null', () => _value == null);
  }

  /// The value is the same instance as [expected].
  void identicalTo(T? expected) {
    _check(
      () => 'is identical to ${literal(expected)}',
      () => identical(_value, expected),
    );
  }

  /// The value is a [R], continue with conditions of [R].
  Expectation<R> isA<R>() {
    final passes = _evaluates && _value is R;
    _check(() => 'is a $R', () => _value is R);
    return passes
        ? Expectation<R>._(_run, _label, _value)
        : Expectation<R>._dead(_run, _label);
  }

  /// The value equals [expected], comparing lists, sets and maps by their
  /// elements, also nested ones.
  void deepEquals(Object? expected) {
    _check(
      () => 'deeply equals ${literal(expected)}',
      () => _deepEquals(_value, expected),
    );
  }
}

/// Conditions that read into a value.
extension NestedExpectation<T extends Object> on Expectation<T?> {
  /// The value is not `null`, continue with conditions of the non-null value.
  Expectation<T> isNotNull() {
    final passes = _evaluates && _value != null;
    _check(() => 'is not null', () => _value != null);
    return passes
        ? Expectation<T>._(_run, _label, _value)
        : Expectation<T>._dead(_run, _label);
  }

  /// Continues with the [name]d part of the value, read with [get].
  ///
  /// ```dart
  /// match: (it) => it.has((style) => style.fontSize, 'fontSize').equals(14)
  /// ```
  ///
  /// A `null` value fails, its parts can't be read.
  @useResult
  Expectation<R> has<R>(R Function(T value) get, String name) {
    final label = '${_label}has $name that: ';
    if (!_evaluates) {
      return Expectation<R>._dead(_run, label);
    }
    final value = _value;
    if (value is! T) {
      _fail('has $name', literal(value));
      return Expectation<R>._dead(_run, label);
    }
    final R read;
    try {
      read = get(value);
    } catch (e, stackTrace) {
      _fail('has $name', '$e', stackTrace);
      return Expectation<R>._dead(_run, label);
    }
    return Expectation<R>._(_run, label, read);
  }
}

/// Conditions for `bool` values.
extension BoolExpectation on Expectation<bool?> {
  /// The value is `true`.
  void isTrue() {
    _check(() => 'is true', () => _value == true);
  }

  /// The value is `false`.
  void isFalse() {
    _check(() => 'is false', () => _value == false);
  }
}

/// Conditions for values that can be ordered, like numbers, [Duration] or
/// [DateTime].
extension ComparableExpectation<C> on Expectation<Comparable<C>?> {
  // num.compareTo orders NaN and distinguishes signed zeros. Use the
  // ordering of the numeric operators for those cases.
  void _compare(String relation, C other, bool Function(int) accepts) {
    _checkValue<Comparable<C>>(() => 'is $relation ${literal(other)}', (value) {
      final Object number = value;
      if (number is num && other is num) {
        if (number.isNaN || other.isNaN) {
          return false;
        }
        if (number == other) {
          return accepts(0);
        }
      }
      return accepts(value.compareTo(other));
    });
  }

  /// The value is greater than [other].
  void isGreaterThan(C other) {
    _compare('greater than', other, (order) => order > 0);
  }

  /// The value is greater than or equal to [other].
  void isGreaterOrEqual(C other) {
    _compare('greater than or equal to', other, (order) => order >= 0);
  }

  /// The value is less than [other].
  void isLessThan(C other) {
    _compare('less than', other, (order) => order < 0);
  }

  /// The value is less than or equal to [other].
  void isLessOrEqual(C other) {
    _compare('less than or equal to', other, (order) => order <= 0);
  }
}

/// Conditions for numbers.
extension NumExpectation on Expectation<num?> {
  /// The value is within [delta] of [expected].
  void isCloseTo(num expected, num delta) {
    _checkValue(() => 'is within ${literal(delta)} of ${literal(expected)}', (
      num value,
    ) {
      if (value is int && expected is int) {
        if (delta.isNaN || delta < 0) {
          return false;
        }
        if (delta.isInfinite) {
          return true;
        }
        // BigInt, so values near the int limits don't overflow
        final distance = (BigInt.from(value) - BigInt.from(expected)).abs();
        return distance <= BigInt.from(delta);
      }
      return (value - expected).abs() <= delta;
    });
  }
}

/// Conditions for strings.
extension StringExpectation on Expectation<String?> {
  /// The value contains [pattern].
  void contains(Pattern pattern) {
    _checkValue(
      () => 'contains ${literal(pattern)}',
      (String value) => value.contains(pattern),
    );
  }

  /// The value starts with [pattern].
  void startsWith(Pattern pattern) {
    _checkValue(
      () => 'starts with ${literal(pattern)}',
      (String value) => value.startsWith(pattern),
    );
  }

  /// The value ends with [suffix].
  void endsWith(String suffix) {
    _checkValue(
      () => 'ends with ${literal(suffix)}',
      (String value) => value.endsWith(suffix),
    );
  }

  /// The whole value matches [pattern].
  void matchesPattern(Pattern pattern) {
    _checkValue(() => 'matches ${literal(pattern)}', (String value) {
      if (pattern is String) {
        return value == pattern;
      }
      if (pattern is RegExp) {
        // Require the end of the input even when $ matches a line ending.
        // This lets alternatives backtrack until the whole string matches.
        final whole = RegExp(
          '(?:${pattern.pattern})'
          r'(?![\s\S])',
          multiLine: pattern.isMultiLine,
          caseSensitive: pattern.isCaseSensitive,
          unicode: pattern.isUnicode,
          dotAll: pattern.isDotAll,
        );
        return whole.matchAsPrefix(value) != null;
      }
      return pattern
          .allMatches(value)
          .any((it) => it.start == 0 && it.end == value.length);
    });
  }

  /// The value is the empty string.
  void isEmpty() {
    _checkValue(() => 'is empty', (String value) => value.isEmpty);
  }

  /// The value is not the empty string.
  void isNotEmpty() {
    _checkValue(() => 'is not empty', (String value) => value.isNotEmpty);
  }
}

/// Conditions for iterables.
extension IterableExpectation<E> on Expectation<Iterable<E>?> {
  /// The number of elements.
  @useResult
  Expectation<int> get length => has((it) => it.length, 'length');

  /// The first element, fails when there is none.
  @useResult
  Expectation<E> get first => has((it) => it.first, 'first');

  /// The value contains [element].
  void contains(E element) {
    _checkValue(
      () => 'contains ${literal(element)}',
      (Iterable<E> value) => value.contains(element),
    );
  }

  /// The value has no elements.
  void isEmpty() {
    _checkValue(() => 'is empty', (Iterable<E> value) => value.isEmpty);
  }

  /// The value has elements.
  void isNotEmpty() {
    _checkValue(() => 'is not empty', (Iterable<E> value) => value.isNotEmpty);
  }

  /// The value has the same elements as [expected], in any order.
  void unorderedEquals(Iterable<E> expected) {
    _checkValue(() => 'unordered equals ${literal(expected)}', (
      Iterable<E> value,
    ) {
      final remaining = expected.toList();
      for (final element in value) {
        if (!remaining.remove(element)) {
          return false;
        }
      }
      return remaining.isEmpty;
    });
  }

  /// Every element meets [condition].
  ///
  /// The failure names the first element that doesn't, e.g.
  /// `actual: element at 1 <-2>`.
  void every(void Function(Expectation<E> element) condition) {
    _rejectAsync(condition);

    String clause([String? failed]) {
      final description = failed ?? describeCondition(condition).join(' and ');
      return description.isEmpty
          ? 'every element'
          : 'every element $description';
    }

    if (!_evaluates) {
      _check(clause, () => true);
      return;
    }
    final value = _value;
    if (value is! Iterable<E>) {
      _check(clause, () => false);
      return;
    }
    final Iterator<E> iterator;
    try {
      iterator = value.iterator;
    } catch (e, stackTrace) {
      _fail(clause(), 'iterating threw $e', stackTrace);
      return;
    }
    var index = 0;
    while (true) {
      final E element;
      try {
        if (!iterator.moveNext()) {
          return;
        }
        element = iterator.current;
      } catch (e, stackTrace) {
        // the iterable itself threw while iterating
        _fail(clause(), 'element at $index threw $e', stackTrace);
        return;
      }
      final failure = checkCondition(element, condition);
      if (failure != null) {
        _fail(
          clause(failure.clause),
          'element at $index ${failure.actual}',
          failure.stackTrace,
        );
        return;
      }
      index++;
    }
  }
}

/// Why a value didn't meet a condition.
final class ExpectationFailure {
  ExpectationFailure._(this.clause, this.actual, [this.stackTrace]);

  /// The clause of the condition that failed, e.g. `equals <3>`.
  final String clause;

  /// What was found instead, e.g. `<5>`.
  final String actual;

  /// Where a condition or a getter of [NestedExpectation.has] threw, `null`
  /// when the value just didn't match.
  final StackTrace? stackTrace;
}

class _Run {
  _Run({required this.evaluating});

  /// `false` when only collecting the clauses of a condition.
  final bool evaluating;

  final List<String> clauses = [];

  ExpectationFailure? failure;
}

/// The clauses of [condition], e.g. `['is greater than <1>', 'is less than <5>']`.
///
/// Runs [condition] without a value, so it must not read anything but the
/// [Expectation] it receives.
List<String> describeCondition<T>(void Function(Expectation<T>) condition) {
  _rejectAsync(condition);
  final run = _Run(evaluating: false);
  condition(Expectation<T>._dead(run, ''));
  return run.clauses;
}

/// Checks [value] against [condition], returns `null` when it passes.
///
/// [value] may be `null` for a non-nullable [T], when a prop has no value.
ExpectationFailure? checkCondition<T>(
  T? value,
  void Function(Expectation<T>) condition,
) {
  _rejectAsync(condition);
  final run = _Run(evaluating: true);
  condition(Expectation<T>._(run, '', value));
  return run.failure;
}

void _rejectAsync<T>(void Function(Expectation<T>) condition) {
  // an async condition would return before it checked anything, and pass
  if (condition is Future<void> Function(Expectation<T>)) {
    throw ArgumentError.value(
      condition,
      'condition',
      'must be synchronous, it would pass before it checked anything',
    );
  }
}

/// [object] for a failure message: strings quoted, other values in `<>`.
///
/// Collections print their first [_maxItems] elements, a collection that
/// contains itself prints `(recursive)` instead of recursing forever. Never
/// throws, a value that can't be printed names its type instead.
String literal(Object? object) {
  try {
    return _literal(object);
  } catch (e) {
    return '<${object.runtimeType}, printing it threw $e>';
  }
}

const _maxItems = 25;

String _literal(Object? object, [Set<Object>? seen]) {
  if (object is String) {
    final escaped = object
        .replaceAll(r'\', r'\\')
        .replaceAll('\n', r'\n')
        .replaceAll("'", r"\'");
    return "'$escaped'";
  }
  if (object is RegExp) {
    return '/${object.pattern}/';
  }
  if (object == null || (object is! Map && object is! Iterable)) {
    return '<$object>';
  }
  final active = seen ?? Set<Object>.identity();
  if (!active.add(object)) {
    return '(recursive)';
  }
  try {
    if (object is Map) {
      final entries = object.entries.map((e) {
        return '${_literal(e.key, active)}: ${_literal(e.value, active)}';
      });
      return '{${_join(entries)}}';
    }
    final iterable = object as Iterable;
    final open = iterable is List ? '[' : (iterable is Set ? '{' : '(');
    final close = iterable is List ? ']' : (iterable is Set ? '}' : ')');
    return '$open${_join(iterable.map((e) => _literal(e, active)))}$close';
  } finally {
    active.remove(object);
  }
}

/// Joins the first [_maxItems] of [items], lazily, so an endless iterable
/// still prints.
String _join(Iterable<String> items) {
  final shown = items.take(_maxItems + 1).toList();
  if (shown.length > _maxItems) {
    return '${shown.take(_maxItems).join(', ')}, ...';
  }
  return shown.join(', ');
}

bool _deepEquals(Object? a, Object? b, [List<(Object?, Object?)>? visiting]) {
  if (identical(a, b)) {
    return true;
  }
  if (a is! Map && a is! Iterable && b is! Map && b is! Iterable) {
    return a == b;
  }
  // a pair already being compared further up is equal unless proven otherwise,
  // so a collection that contains itself doesn't recurse forever
  final stack = visiting ?? [];
  if (stack.any((pair) => identical(pair.$1, a) && identical(pair.$2, b))) {
    return true;
  }
  stack.add((a, b));
  try {
    return _deepEqualsUnvisited(a, b, stack);
  } finally {
    stack.removeLast();
  }
}

bool _deepEqualsUnvisited(
  Object? a,
  Object? b,
  List<(Object?, Object?)> visiting,
) {
  if (a is Map || b is Map) {
    if (a is! Map || b is! Map || a.length != b.length) {
      return false;
    }
    for (final key in a.keys) {
      if (!b.containsKey(key) || !_deepEquals(a[key], b[key], visiting)) {
        return false;
      }
    }
    return true;
  }
  if (a is Set || b is Set) {
    if (a is! Set || b is! Set || a.length != b.length) {
      return false;
    }
    // match every element once, a set may hold elements that are deeply equal
    final remaining = b.toList();
    for (final x in a) {
      final index = remaining.indexWhere((y) => _deepEquals(x, y, visiting));
      if (index == -1) {
        return false;
      }
      remaining.removeAt(index);
    }
    return true;
  }
  if (a is Iterable && b is Iterable) {
    final itA = a.iterator;
    final itB = b.iterator;
    while (true) {
      final hasA = itA.moveNext();
      final hasB = itB.moveNext();
      if (hasA != hasB) {
        return false;
      }
      if (!hasA) {
        return true;
      }
      if (!_deepEquals(itA.current, itB.current, visiting)) {
        return false;
      }
    }
  }
  return a == b;
}

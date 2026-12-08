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
/// first. Conditions that compare with a given value accept it when that value
/// is `null` too ([ObjectExpectation.equals], [ObjectExpectation.identicalTo],
/// [ObjectExpectation.deepEquals]), [ObjectExpectation.isNull] and
/// `isA<String?>()` accept it, and [satisfies] hands it to its test for a
/// nullable [T]. Every other condition fails on it with `actual: <null>`.
///
/// For a prop, [T] is the non-nullable type of the value, even when the prop
/// can be `null`. Pass the nullable type to compare with `null`:
/// `hasWidgetProp<int?>(prop: maxLines, match: (it) => it.equals(null))`, or
/// use `isNull()`.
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
  Expectation._(this._run, this._label, this._value, {required bool alive})
    : _alive = alive;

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
    _check(description, () {
      final value = _value;
      // null where T is non-nullable: the prop had no value
      if (value is! T) {
        return false;
      }
      return test(value);
    });
  }

  void _check(String description, bool Function() test) {
    final clause = '$_label$description';
    _run.clauses.add(clause);
    if (!_run.evaluating || !_alive || _run.failure != null) {
      return;
    }
    final bool passed;
    try {
      passed = test();
    } catch (e, stackTrace) {
      _run.failure = ExpectationFailure._(clause, '$e', stackTrace);
      return;
    }
    if (!passed) {
      _run.failure = ExpectationFailure._(clause, literal(_value));
    }
  }

  /// Records [clause] as failed with [actual]. Only call it while
  /// [_evaluates].
  void _fail(String clause, String actual, [StackTrace? stackTrace]) {
    final labeled = '$_label$clause';
    _run.clauses.add(labeled);
    _run.failure = ExpectationFailure._(labeled, actual, stackTrace);
  }

  /// Like [_check], but a `null` value fails without calling [test].
  void _checkValue<V extends Object>(
    String description,
    bool Function(V value) test,
  ) {
    _check(description, () {
      final value = _value;
      if (value == null) {
        return false;
      }
      return test(value as V);
    });
  }

  Expectation<R> _nest<R>(String label, R Function() read, bool alive) {
    if (!alive) {
      return Expectation<R>._(_run, label, null, alive: false);
    }
    return Expectation<R>._(_run, label, read(), alive: true);
  }

  bool get _evaluates => _run.evaluating && _alive && _run.failure == null;
}

/// Conditions for every value.
extension ObjectExpectation<T> on Expectation<T> {
  /// The value is `==` to [expected], which can be `null` for a nullable [T].
  void equals(T expected) {
    _check('equals ${literal(expected)}', () => _value == expected);
  }

  /// The value is `null`.
  void isNull() {
    _check('is null', () => _value == null);
  }

  /// The value is the same instance as [expected].
  void identicalTo(T expected) {
    _check('is identical to ${literal(expected)}', () {
      return identical(_value, expected);
    });
  }

  /// The value is a [R], continue with conditions of [R].
  Expectation<R> isA<R>() {
    final passes = _evaluates && _value is R;
    _check('is a $R', () => _value is R);
    return _nest<R>(_label, () => _value as R, passes);
  }

  /// The value equals [expected], comparing lists, sets and maps by their
  /// elements, also nested ones.
  void deepEquals(Object? expected) {
    _check('deeply equals ${literal(expected)}', () {
      return _deepEquals(_value, expected);
    });
  }
}

/// Conditions that read into a value.
extension NestedExpectation<T extends Object> on Expectation<T?> {
  /// The value is not `null`, continue with conditions of the non-null value.
  Expectation<T> isNotNull() {
    final passes = _evaluates && _value != null;
    _check('is not null', () => _value != null);
    return _nest<T>(_label, () => _value! as T, passes);
  }

  /// Continues with the [name]d part of the value, read with [get].
  ///
  /// ```dart
  /// match: (it) => it.has((style) => style.fontSize, 'fontSize').equals(14)
  /// ```
  ///
  /// A `null` value fails, its parts can't be read.
  Expectation<R> has<R>(R Function(T value) get, String name) {
    final label = '${_label}has $name that: ';
    if (!_evaluates) {
      return _nest<R>(label, () => throw StateError('not evaluating'), false);
    }
    final value = _value;
    if (value == null) {
      _check('has $name', () => false);
      return _nest<R>(label, () => throw StateError('null'), false);
    }
    final R read;
    try {
      read = get(value as T);
    } catch (e, stackTrace) {
      _fail('has $name', '$e', stackTrace);
      return _nest<R>(label, () => throw StateError('threw'), false);
    }
    return _nest<R>(label, () => read, true);
  }
}

/// Conditions for `bool` values.
extension BoolExpectation on Expectation<bool?> {
  /// The value is `true`.
  void isTrue() {
    _check('is true', () => _value == true);
  }

  /// The value is `false`.
  void isFalse() {
    _check('is false', () => _value == false);
  }
}

/// Conditions for values that can be ordered, like numbers, [Duration] or
/// [DateTime].
extension ComparableExpectation<C> on Expectation<Comparable<C>?> {
  /// The value is greater than [other].
  void isGreaterThan(C other) {
    _checkValue('is greater than ${literal(other)}', (Comparable<C> value) {
      return value.compareTo(other) > 0;
    });
  }

  /// The value is greater than or equal to [other].
  void isGreaterOrEqual(C other) {
    _checkValue('is greater than or equal to ${literal(other)}', (
      Comparable<C> value,
    ) {
      return value.compareTo(other) >= 0;
    });
  }

  /// The value is less than [other].
  void isLessThan(C other) {
    _checkValue('is less than ${literal(other)}', (Comparable<C> value) {
      return value.compareTo(other) < 0;
    });
  }

  /// The value is less than or equal to [other].
  void isLessOrEqual(C other) {
    _checkValue('is less than or equal to ${literal(other)}', (
      Comparable<C> value,
    ) {
      return value.compareTo(other) <= 0;
    });
  }
}

/// Conditions for numbers.
extension NumExpectation on Expectation<num?> {
  /// The value is within [delta] of [expected].
  void isCloseTo(num expected, num delta) {
    _checkValue('is within ${literal(delta)} of ${literal(expected)}', (
      num value,
    ) {
      if (value is int && expected is int && delta is int) {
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
    _checkValue('contains ${literal(pattern)}', (String value) {
      return value.contains(pattern);
    });
  }

  /// The value starts with [pattern].
  void startsWith(Pattern pattern) {
    _checkValue('starts with ${literal(pattern)}', (String value) {
      return value.startsWith(pattern);
    });
  }

  /// The value ends with [suffix].
  void endsWith(String suffix) {
    _checkValue('ends with ${literal(suffix)}', (String value) {
      return value.endsWith(suffix);
    });
  }

  /// The whole value matches [pattern].
  void matchesPattern(Pattern pattern) {
    _checkValue('matches ${literal(pattern)}', (String value) {
      if (pattern is String) {
        return value == pattern;
      }
      if (pattern is RegExp) {
        // anchored, so the engine backtracks to a match of the whole value
        final whole = RegExp(
          '^(?:${pattern.pattern})\$',
          caseSensitive: pattern.isCaseSensitive,
          unicode: pattern.isUnicode,
          dotAll: pattern.isDotAll,
        );
        return whole.hasMatch(value);
      }
      return pattern.allMatches(value).any((it) => it.group(0) == value);
    });
  }

  /// The value is the empty string.
  void isEmpty() {
    _checkValue('is empty', (String value) => value.isEmpty);
  }

  /// The value is not the empty string.
  void isNotEmpty() {
    _checkValue('is not empty', (String value) => value.isNotEmpty);
  }
}

/// Conditions for iterables.
extension IterableExpectation<E> on Expectation<Iterable<E>?> {
  /// The number of elements.
  Expectation<int> get length => has((it) => it.length, 'length');

  /// The first element, fails when there is none.
  Expectation<E> get first => has((it) => it.first, 'first');

  /// The value contains [element].
  void contains(E element) {
    _checkValue('contains ${literal(element)}', (Iterable<E> value) {
      return value.contains(element);
    });
  }

  /// The value has no elements.
  void isEmpty() {
    _checkValue('is empty', (Iterable<E> value) => value.isEmpty);
  }

  /// The value has elements.
  void isNotEmpty() {
    _checkValue('is not empty', (Iterable<E> value) => value.isNotEmpty);
  }

  /// The value has the same elements as [expected], in any order.
  void unorderedEquals(Iterable<E> expected) {
    _checkValue('unordered equals ${literal(expected)}', (Iterable<E> value) {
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
    String clause([String? failed]) {
      final description = failed ?? describeCondition(condition).join(' and ');
      return [
        'every element',
        if (description.isNotEmpty) description,
      ].join(' ');
    }

    if (!_evaluates) {
      _check(clause(), () => true);
      return;
    }
    final value = _value;
    if (value is! Iterable<E>) {
      _check(clause(), () => false);
      return;
    }
    var index = 0;
    try {
      for (final element in value) {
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
    } catch (e, stackTrace) {
      // the iterable itself threw while iterating
      _fail(clause(), 'element at $index threw $e', stackTrace);
    }
    // passed: no clause needed, only describing collects them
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
  condition(Expectation<T>._(run, '', null, alive: false));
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
  condition(Expectation<T>._(run, '', value, alive: true));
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
    return _literal(object, Set.identity());
  } catch (e) {
    return '<${object.runtimeType}, printing it threw $e>';
  }
}

const _maxItems = 25;

String _literal(Object? object, Set<Object> seen) {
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
  if (object is! Map && object is! Iterable) {
    return '<$object>';
  }
  if (seen.contains(object)) {
    return '(recursive)';
  }
  final inner = Set<Object>.identity()
    ..addAll(seen)
    ..add(object!);
  if (object is Map) {
    final entries = object.entries.map((e) {
      return '${_literal(e.key, inner)}: ${_literal(e.value, inner)}';
    });
    return '{${_join(entries)}}';
  }
  final iterable = object as Iterable;
  final open = iterable is List ? '[' : (iterable is Set ? '{' : '(');
  final close = iterable is List ? ']' : (iterable is Set ? '}' : ')');
  return '$open${_join(iterable.map((e) => _literal(e, inner)))}$close';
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
    final listA = a.toList();
    final listB = b.toList();
    if (listA.length != listB.length) {
      return false;
    }
    for (var i = 0; i < listA.length; i++) {
      if (!_deepEquals(listA[i], listB[i], visiting)) {
        return false;
      }
    }
    return true;
  }
  return a == b;
}

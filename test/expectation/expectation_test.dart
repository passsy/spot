import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot/src/expectation/expectation.dart';

void main() {
  group('equals', () {
    test('passes on an equal value', () {
      _passes(3, (it) => it.equals(3));
      _passes('a', (it) => it.equals('a'));
    });

    test('fails on another value', () {
      _fails(4, (it) => it.equals(3), clause: 'equals <3>', actual: '<4>');
      _fails('b', (it) => it.equals('a'), clause: "equals 'a'", actual: "'b'");
    });

    test('a nullable value can equal null', () {
      _passes<int?>(null, (it) => it.equals(null));
      _passes<int>(null, (it) => it.equals(null));
      _fails<int?>(3, (it) => it.equals(null), clause: 'equals <null>');
      _fails<int?>(null, (it) => it.equals(3), actual: '<null>');
    });

    test('equals is sound when upcast to a supertype expectation', () {
      void checkAsNum(Expectation<num> it) => it.equals(1.5);
      _fails<int>(1, checkAsNum, clause: 'equals <1.5>', actual: '<1>');
    });
  });

  group('isNull and isNotNull', () {
    test('isNull passes only on null', () {
      _passes<int?>(null, (it) => it.isNull());
      _fails<int?>(3, (it) => it.isNull(), clause: 'is null', actual: '<3>');
    });

    test('isNull passes on null for a non-nullable type', () {
      // a prop of a non-nullable type that has no value
      _passes<int>(null, (it) => it.isNull());
    });

    test('isNotNull continues with the value', () {
      _passes<int?>(3, (it) => it.isNotNull().equals(3));
      _fails<int?>(
        null,
        (it) => it.isNotNull().equals(3),
        clause: 'is not null',
        actual: '<null>',
      );
      _fails<int?>(4, (it) => it.isNotNull().equals(3), clause: 'equals <3>');
    });
  });

  group('identicalTo', () {
    test('passes on the same instance only', () {
      final list = [1];
      _passes<List<int>>(list, (it) => it.identicalTo(list));
      _fails<List<int>>(
        [1],
        (it) => it.identicalTo(list),
        clause: 'is identical to [<1>]',
      );
    });
  });

  group('isA', () {
    test('continues with the type', () {
      _passes<Object>('a', (it) => it.isA<String>().equals('a'));
      _fails<Object>(
        'b',
        (it) => it.isA<String>().equals('a'),
        clause: "equals 'a'",
      );
    });

    test('fails on another type without checking further', () {
      _fails<Object>(
        1,
        (it) => it.isA<String>().satisfies('never runs', (_) => fail('ran')),
        clause: 'is a String',
        actual: '<1>',
      );
      _fails<Object?>(null, (it) => it.isA<String>(), clause: 'is a String');
    });

    test('describes itself and what follows', () {
      expect(
        describeCondition<Object>((it) => it.isA<String>().startsWith('a')),
        ['is a String', "starts with 'a'"],
      );
    });
  });

  group('deepEquals', () {
    test('compares lists, maps and sets by their elements', () {
      _passes<Object>([
        {'a': 1},
      ], (it) => it.deepEquals(_nested()));
      _passes<Object>({1, 2}, (it) => it.deepEquals({2, 1}));
      final map = {
        'a': [1],
      };
      final mapCopy = {
        'a': [1],
      };
      _passes<Object>(map, (it) => it.deepEquals(mapCopy));
    });

    test('fails on a different element, order or length', () {
      _fails<Object>(
        [2, 1],
        (it) => it.deepEquals([1, 2]),
        clause: 'deeply equals [<1>, <2>]',
        actual: '[<2>, <1>]',
      );
      _fails<Object>([1], (it) => it.deepEquals([1, 2]));
      _fails<Object>({'a': 1}, (it) => it.deepEquals({'a': 2}));
      _fails<Object>({'a': 1}, (it) => it.deepEquals({'b': 1}));
      _fails<Object>({1}, (it) => it.deepEquals({1, 2}));
    });
  });

  group('has', () {
    test('names the nested value', () {
      void length(Expectation<String> it) {
        it.has((s) => s.length, 'length').equals(3);
      }

      expect(describeCondition(length), ['has length that: equals <3>']);
      _passes('abc', length);
      _fails(
        'Saved',
        length,
        clause: 'has length that: equals <3>',
        actual: '<5>',
      );
    });

    test('nests', () {
      void firstLength(Expectation<List<String>> it) {
        it
            .has((l) => l.first, 'first')
            .has((s) => s.length, 'length')
            .equals(1);
      }

      _passes(['a'], firstLength);
      _fails(
        ['ab'],
        firstLength,
        clause: 'has first that: has length that: equals <1>',
      );
    });

    test('fails on null instead of reading', () {
      _fails<TextStyle?>(
        null,
        (it) => it.has((s) => s.fontSize, 'fontSize').isNull(),
        clause: 'has fontSize',
        actual: '<null>',
      );
    });

    test('a throwing getter fails with its stack trace', () {
      final failure = checkCondition<String>(
        'a',
        (it) => it.has<int>(_throwBoom, 'length').equals(1),
      );
      expect(failure?.clause, 'has length');
      expect(failure?.actual, 'Bad state: boom');
      expect(failure?.stackTrace.toString(), contains('_throwBoom'));
    });

    test('describing does not call the getter', () {
      expect(
        describeCondition<String>(
          (it) => it.has<int>(_throwBoom, 'length').equals(1),
        ),
        ['has length that: equals <1>'],
      );
    });
  });

  group('satisfies', () {
    test('passes and fails with the test', () {
      _passes(4, (it) => it.satisfies('is even', (v) => v.isEven));
      _fails(
        3,
        (it) => it.satisfies('is even', (v) => v.isEven),
        clause: 'is even',
        actual: '<3>',
      );
    });

    test('a nullable type hands null to the test', () {
      _passes<int?>(null, (it) => it.satisfies('is null', (v) => v == null));
    });

    test('fails on null for a non-nullable type without calling the test', () {
      _fails<int>(
        null,
        (it) => it.satisfies('is even', (v) => fail('called with $v')),
        clause: 'is even',
        actual: '<null>',
      );
    });

    test('a throwing test fails with its stack trace', () {
      final failure = checkCondition(
        1,
        (it) => it.satisfies('is fine', (v) => _throwBoom(v) == 0),
      );
      expect(failure?.clause, 'is fine');
      expect(failure?.actual, 'Bad state: boom');
      expect(failure?.stackTrace.toString(), contains('_throwBoom'));
    });

    test('describing does not call the test', () {
      expect(
        describeCondition<int>(
          (it) => it.satisfies('is even', (_) => fail('called')),
        ),
        ['is even'],
      );
    });
  });

  group('isTrue and isFalse', () {
    test('pass and fail', () {
      _passes(true, (it) => it.isTrue());
      _passes(false, (it) => it.isFalse());
      _fails(false, (it) => it.isTrue(), clause: 'is true', actual: '<false>');
      _fails(true, (it) => it.isFalse(), clause: 'is false', actual: '<true>');
    });

    test('fail on null', () {
      _fails<bool?>(null, (it) => it.isTrue(), actual: '<null>');
      _fails<bool?>(null, (it) => it.isFalse(), actual: '<null>');
    });
  });

  group('comparisons', () {
    test('isGreaterThan excludes the bound', () {
      _passes(2, (it) => it.isGreaterThan(1));
      _fails(
        1,
        (it) => it.isGreaterThan(1),
        clause: 'is greater than <1>',
        actual: '<1>',
      );
    });

    test('isGreaterOrEqual includes the bound', () {
      _passes(1, (it) => it.isGreaterOrEqual(1));
      _fails(
        0,
        (it) => it.isGreaterOrEqual(1),
        clause: 'is greater than or equal to <1>',
      );
    });

    test('isLessThan excludes the bound', () {
      _passes(0, (it) => it.isLessThan(1));
      _fails(1, (it) => it.isLessThan(1), clause: 'is less than <1>');
    });

    test('isLessOrEqual includes the bound', () {
      _passes(1, (it) => it.isLessOrEqual(1));
      _fails(
        2,
        (it) => it.isLessOrEqual(1),
        clause: 'is less than or equal to <1>',
      );
    });

    test('work on any Comparable', () {
      _passes(
        const Duration(seconds: 2),
        (it) => it.isGreaterThan(const Duration(seconds: 1)),
      );
      _passes('b', (it) => it.isGreaterThan('a'));
    });

    test('fail on null', () {
      _fails<int?>(null, (it) => it.isGreaterThan(1), actual: '<null>');
      _fails<int?>(null, (it) => it.isGreaterOrEqual(1), actual: '<null>');
      _fails<int?>(null, (it) => it.isLessThan(1), actual: '<null>');
      _fails<int?>(null, (it) => it.isLessOrEqual(1), actual: '<null>');
    });
  });

  group('isCloseTo', () {
    test('passes within the delta, including its bounds', () {
      _passes(11, (it) => it.isCloseTo(10, 1));
      _passes(9, (it) => it.isCloseTo(10, 1));
    });

    test('fails outside the delta and on null', () {
      _fails(
        12,
        (it) => it.isCloseTo(10, 1),
        clause: 'is within <1> of <10>',
        actual: '<12>',
      );
      _fails<int?>(null, (it) => it.isCloseTo(10, 1), actual: '<null>');
    });
  });

  group('strings', () {
    test('contains a string or pattern', () {
      _passes('Saved', (it) => it.contains('ave'));
      _passes('Saved', (it) => it.contains(RegExp('a.e')));
      _fails(
        'Saved',
        (it) => it.contains('x'),
        clause: "contains 'x'",
        actual: "'Saved'",
      );
      _fails('Saved', (it) => it.contains(RegExp('x')), clause: 'contains /x/');
    });

    test('startsWith and endsWith', () {
      _passes('Saved', (it) => it.startsWith('Sa'));
      _passes('Saved', (it) => it.startsWith(RegExp('S.v')));
      _fails('Saved', (it) => it.startsWith('ve'), clause: "starts with 've'");
      _passes('Saved', (it) => it.endsWith('ed'));
      _fails('Saved', (it) => it.endsWith('Sa'), clause: "ends with 'Sa'");
    });

    test('matchesPattern matches the whole string', () {
      _passes('Saved', (it) => it.matchesPattern(RegExp('S.*d')));
      _passes('Saved', (it) => it.matchesPattern('Saved'));
      _fails(
        'Saved',
        (it) => it.matchesPattern('Save'),
        clause: "matches 'Save'",
      );
      _fails(
        'Saved',
        (it) => it.matchesPattern(RegExp('ave')),
        clause: 'matches /ave/',
      );
    });

    test('isEmpty and isNotEmpty', () {
      _passes('', (it) => it.isEmpty());
      _passes('a', (it) => it.isNotEmpty());
      _fails('a', (it) => it.isEmpty(), clause: 'is empty', actual: "'a'");
      _fails('', (it) => it.isNotEmpty(), clause: 'is not empty', actual: "''");
    });

    test('fail on null', () {
      _fails<String?>(null, (it) => it.contains('a'), actual: '<null>');
      _fails<String?>(null, (it) => it.startsWith('a'), actual: '<null>');
      _fails<String?>(null, (it) => it.endsWith('a'), actual: '<null>');
      _fails<String?>(null, (it) => it.matchesPattern('a'), actual: '<null>');
      _fails<String?>(null, (it) => it.isEmpty(), actual: '<null>');
      _fails<String?>(null, (it) => it.isNotEmpty(), actual: '<null>');
    });
  });

  group('iterables', () {
    test('contains an element', () {
      _passes([1, 2], (it) => it.contains(2));
      _fails(
        [1, 2],
        (it) => it.contains(3),
        clause: 'contains <3>',
        actual: '[<1>, <2>]',
      );
    });

    test('isEmpty and isNotEmpty', () {
      _passes(<int>[], (it) => it.isEmpty());
      _passes([1], (it) => it.isNotEmpty());
      _fails([1], (it) => it.isEmpty(), clause: 'is empty');
      _fails(<int>[], (it) => it.isNotEmpty(), clause: 'is not empty');
    });

    test('unorderedEquals ignores the order, not duplicates', () {
      _passes([1, 2], (it) => it.unorderedEquals([2, 1]));
      _fails(
        [1, 2],
        (it) => it.unorderedEquals([1]),
        clause: 'unordered equals [<1>]',
      );
      _fails([1], (it) => it.unorderedEquals([1, 2]));
      _fails([1, 1], (it) => it.unorderedEquals([1, 2]));
    });

    test('every element meets the condition', () {
      _passes([1, 2], (it) => it.every((e) => e.isGreaterThan(0)));
      _passes(<int>[], (it) => it.every((e) => e.isGreaterThan(0)));
      _fails(
        [1, -2],
        (it) => it.every((e) => e.isGreaterThan(0)),
        clause: 'every element is greater than <0>',
      );
    });

    test('length and first', () {
      _passes([1, 2], (it) => it.length.equals(2));
      _passes([1, 2], (it) => it.first.equals(1));
      _fails(
        [1, 2],
        (it) => it.length.equals(3),
        clause: 'has length that: equals <3>',
        actual: '<2>',
      );
      _fails(<int>[], (it) => it.first.equals(1), clause: 'has first');
    });

    test('fail on null', () {
      _fails<List<int>?>(null, (it) => it.contains(1), actual: '<null>');
      _fails<List<int>?>(null, (it) => it.isEmpty(), actual: '<null>');
      _fails<List<int>?>(null, (it) => it.isNotEmpty(), actual: '<null>');
      _fails<List<int>?>(null, (it) => it.unorderedEquals([]));
      _fails<List<int>?>(
        null,
        (it) => it.every((e) => e.isGreaterThan(0)),
        actual: '<null>',
      );
      _fails<List<int>?>(
        null,
        (it) => it.length.equals(0),
        clause: 'has length',
      );
    });
  });

  group('cascades', () {
    void range(Expectation<int> it) {
      it
        ..isGreaterThan(1)
        ..isLessThan(5);
    }

    test('describe every clause', () {
      expect(describeCondition(range), [
        'is greater than <1>',
        'is less than <5>',
      ]);
    });

    test('all have to pass', () {
      _passes(3, range);
      _fails(0, range, clause: 'is greater than <1>', actual: '<0>');
      _fails(7, range, clause: 'is less than <5>', actual: '<7>');
    });

    test('stop at the first failure', () {
      _fails(0, (it) {
        it
          ..isGreaterThan(1)
          ..satisfies('never runs', (_) => fail('ran after a failure'));
      }, clause: 'is greater than <1>');
    });

    test('no condition passes', () {
      expect(describeCondition<int>((it) {}), isEmpty);
      _passes(1, (it) {});
    });
  });

  group('edge cases', () {
    test('equals compares collections by identity, deepEquals by content', () {
      _fails<List<int>>([1], (it) => it.equals([1]));
      _passes<List<int>>([1], (it) => it.deepEquals([1]));
    });

    test('deepEquals keeps lists, sets and maps apart', () {
      _fails<Object>([1], (it) => it.deepEquals({1}));
      _fails<Object>({1}, (it) => it.deepEquals([1]));
      _fails<Object>({'a': 1}, (it) => it.deepEquals([1]));
    });

    test('deepEquals matches every set element once', () {
      final twoOnes = {
        [1],
        [1],
      };
      final oneAndTwo = {
        [1],
        [2],
      };
      _fails<Object>(twoOnes, (it) => it.deepEquals(oneAndTwo));
      _fails<Object>(oneAndTwo, (it) => it.deepEquals(twoOnes));
    });

    test('isA accepts null for a nullable type', () {
      _passes<Object?>(null, (it) => it.isA<String?>().isNull());
    });

    test('a failed isA skips the conditions that follow', () {
      _fails<Object>(
        1,
        (it) => it
            .isA<String>()
            .has<int>((s) => fail('read $s'), 'length')
            .equals(0),
        clause: 'is a String',
      );
    });

    test('a failed has skips the nested conditions', () {
      _fails<List<int>>(
        <int>[],
        (it) => it.first.satisfies('never runs', (_) => fail('ran')),
        clause: 'has first',
      );
    });

    test('comparisons mix int and double', () {
      _passes(2, (it) => it.isGreaterThan(1.5));
      _passes(1.5, (it) => it.isLessThan(2));
    });

    test('every names the first failing element', () {
      _fails(
        [1, -2, -3],
        (it) => it.every((e) => e.isGreaterThan(0)),
        clause: 'every element is greater than <0>',
        actual: 'element at 1 <-2>',
      );
    });

    test('every without a condition passes', () {
      expect(describeCondition<List<int>>((it) => it.every((e) {})), [
        'every element',
      ]);
      _passes([1], (it) => it.every((e) {}));
    });

    test('every keeps the stack trace of a throwing element condition', () {
      final failure = checkCondition(
        [1],
        (it) =>
            it.every((e) => e.satisfies('is fine', (v) => _throwBoom(v) == 0)),
      );
      expect(failure?.actual, 'element at 0 Bad state: boom');
      expect(failure?.stackTrace.toString(), contains('_throwBoom'));
    });

    test('a condition that throws outside a clause is not caught', () {
      expect(
        () => checkCondition(1, (it) => throw StateError('bug in the test')),
        throwsStateError,
      );
    });

    test('describing walks nested and chained conditions', () {
      expect(
        describeCondition<Object?>((it) {
          it.isNotNull().isA<List<String>>()
            ..length.isGreaterThan(0)
            ..every((e) => e.startsWith('a'));
        }),
        [
          'is not null',
          'is a List<String>',
          'has length that: is greater than <0>',
          "every element starts with 'a'",
        ],
      );
    });
  });

  group('review findings', () {
    test('every reports an iterable that throws while iterating', () {
      final error = StateError('broken iteration');
      final failure = checkCondition(
        _broken(error),
        (it) => it.every((e) => e.isGreaterThan(0)),
      );
      expect(failure?.clause, 'every element is greater than <0>');
      expect(failure?.actual, contains('element at 1 threw'));
      expect(failure?.actual, contains('broken iteration'));
      expect(error.stackTrace, isNotNull);
      expect(failure?.stackTrace.toString(), error.stackTrace.toString());
    });

    test('every reports the clause that failed for the element', () {
      final failure = checkCondition(['abc', 'a', ''], (it) {
        it.every((e) {
          e
            ..isNotEmpty()
            ..has((s) => s.length, 'length').isGreaterThan(2);
        });
      });
      expect(
        failure?.clause,
        'every element has length that: is greater than <2>',
      );
      expect(failure?.actual, 'element at 1 <1>');
    });

    test('multiline anchors work inside a whole-string match', () {
      final lines = RegExp(r'^a$\n^b$', multiLine: true);
      _passes('a\nb', (it) => it.matchesPattern(lines));
      _fails('a\nb\nc', (it) => it.matchesPattern(lines));
      _fails('x\na\nb', (it) => it.matchesPattern(lines));
    });

    test('matchesPattern backtracks to a whole match', () {
      _passes('ab', (it) => it.matchesPattern(RegExp('a|ab')));
      _passes('ab', (it) => it.matchesPattern(RegExp('.*?')));
      _passes(
        'AB',
        (it) => it.matchesPattern(RegExp('ab', caseSensitive: false)),
      );
      _fails('ab\n', (it) => it.matchesPattern(RegExp('ab')));
      _fails('xab', (it) => it.matchesPattern(RegExp('ab', multiLine: true)));
    });

    test('async conditions are rejected instead of passing', () {
      Future<void> asyncMatch(Expectation<int> it) async {
        await Future<void>.value();
        it.equals(2);
      }

      expect(() => checkCondition(1, asyncMatch), throwsArgumentError);
      expect(() => describeCondition<int>(asyncMatch), throwsArgumentError);
    });

    test('comparisons follow IEEE 754 for NaN and -0.0', () {
      _fails(double.nan, (it) => it.isGreaterThan(0));
      _fails(double.nan, (it) => it.isGreaterOrEqual(0));
      _fails(double.nan, (it) => it.isLessThan(0));
      _fails(double.nan, (it) => it.isLessOrEqual(0));
      _fails(0.0, (it) => it.isLessThan(double.nan));
      _fails(double.nan, (it) => it.isLessOrEqual(double.nan));
      _fails(-0.0, (it) => it.isLessThan(0.0));
      _passes(-0.0, (it) => it.isGreaterOrEqual(0.0));
      _passes(-0.0, (it) => it.isLessOrEqual(0.0));
    });

    test('isCloseTo does not overflow at the int limits', () {
      // ints are doubles on the web, there are no 64 bit limits to cross
      if (!identical(1, 1.0)) {
        final min = int.parse('-9223372036854775808');
        final max = int.parse('9223372036854775807');
        _fails(min, (it) => it.isCloseTo(0, 0));
        _fails(min, (it) => it.isCloseTo(max, 1));
        _fails(min, (it) => it.isCloseTo(max, 1.5));
        _passes(max, (it) => it.isCloseTo(max - 1, 1));
        _passes(max, (it) => it.isCloseTo(max - 1, 1.5));
      }
      _passes(1.5, (it) => it.isCloseTo(1, 0.5));
      _fails(10, (it) => it.isCloseTo(10, -1));
      _fails(10, (it) => it.isCloseTo(10, double.nan));
      _passes(10, (it) => it.isCloseTo(0, double.infinity));
    });

    test('every rejects async conditions even on an empty iterable', () {
      Future<void> asyncElement(Expectation<int> it) async {
        await Future<void>.value();
        it.isGreaterThan(0);
      }

      expect(
        () => checkCondition(<int>[], (it) => it.every(asyncElement)),
        throwsArgumentError,
      );
    });

    test('every does not swallow bugs thrown outside a clause', () {
      expect(() {
        checkCondition([1], (it) {
          it.every((e) => throw StateError('bug in the test'));
        });
      }, throwsStateError);
    });

    test('deepEquals short-circuits on an endless iterable', () {
      Iterable<int> guarded() sync* {
        yield 1;
        yield 2;
        yield 3;
        throw StateError('walked past mismatch');
      }

      _fails<Object>([1, 2], (it) => it.deepEquals(guarded()));
      _fails<Object>(guarded(), (it) => it.deepEquals([1, 99]));
    });

    test('deepEquals stops at a collection that contains itself', () {
      final xs = <Object>[];
      xs.add(xs);
      _passes<Object>(xs, (it) => it.deepEquals(xs));
      final ys = <Object>[];
      ys.add(ys);
      _passes<Object>(xs, (it) => it.deepEquals(ys));
    });

    test('deepEquals handles null elements', () {
      _passes(<Object?>[null], (it) => it.deepEquals([null]));
      _fails(<Object?>[null], (it) => it.deepEquals([1]));
    });

    test('deepEquals compares map keys with ==', () {
      // a structural key would need a linear search, keys use ==
      final map = {
        [1]: 2,
      };
      final copy = {
        [1]: 2,
      };
      _fails<Object>(map, (it) => it.deepEquals(copy));
    });

    test('unorderedEquals compares elements with ==, counting them', () {
      _passes(<int?>[1, null, 1], (it) => it.unorderedEquals([1, 1, null]));
      final nested = [
        [1],
      ];
      final copy = [
        [1],
      ];
      _fails<List<List<int>>>(nested, (it) => it.unorderedEquals(copy));
    });

    test('a value that fails to print does not hide the failure', () {
      _fails<Object>(
        0,
        (it) {
          it
            ..equals(1)
            ..equals(_StringBomb());
        },
        clause: 'equals <1>',
        actual: '<0>',
      );
      expect(() {
        describeCondition<Iterable<int>>((it) => it.unorderedEquals(_broken()));
      }, returnsNormally);
    });

    test(
      'null passes conditions that compare with null or a nullable type',
      () {
        _passes<Object?>(null, (it) => it.identicalTo(null));
        _passes<Object?>(null, (it) => it.deepEquals(null));
        _passes<Object?>(null, (it) => it.isA<String?>());
        _fails<Object?>(null, (it) => it.isA<String>(), actual: '<null>');
        _passes<int?>(
          null,
          (it) => it.satisfies('accepts null', (v) => v == null),
        );
      },
    );

    test('extensions on nullable receivers work for non-nullable values', () {
      _passes<int>(4, (it) {
        it
          ..isGreaterThan(3.5)
          ..isCloseTo(4, 0);
      });
      _fails<int>(null, (it) => it.isCloseTo(4, 0), actual: '<null>');
    });

    test('a failure skips later getters and tests', () {
      var reads = 0;
      void condition(Expectation<String?> it) {
        it.isNotNull().has<int?>((_) {
          reads++;
          return null;
        }, 'child').isNull();
      }

      expect(describeCondition(condition), [
        'is not null',
        'has child that: is null',
      ]);
      expect(reads, 0);
      _fails<String?>(null, condition, clause: 'is not null', actual: '<null>');
      expect(reads, 0);
      // a getter that returns null is a live value
      _passes<String?>('parent', condition);
      expect(reads, 1);

      var tests = 0;
      _fails(0, (it) {
        it
          ..isGreaterThan(1)
          ..satisfies('counts', (_) {
            tests++;
            return true;
          });
      });
      expect(tests, 0);
    });

    test('every runs its condition once per element when it passes', () {
      var calls = 0;
      void element(Expectation<int> e) {
        calls++;
        e.isGreaterThan(0);
      }

      _passes([1, 2], (it) => it.every(element));
      expect(calls, 2);
      calls = 0;
      _passes(<int>[], (it) => it.every(element));
      expect(calls, 0);
    });
  });

  group('literal', () {
    test('quotes strings and escapes quotes and line breaks', () {
      expect(literal('a'), "'a'");
      expect(literal("it's"), r"'it\'s'");
      expect(literal('a\nb'), r"'a\nb'");
    });

    test('wraps other values in <>', () {
      expect(literal(null), '<null>');
      expect(literal(3), '<3>');
      expect(literal(true), '<true>');
    });

    test('prints collections element by element', () {
      expect(literal([1, 'a']), "[<1>, 'a']");
      expect(literal({1}), '{<1>}');
      expect(literal({'a': 1}), "{'a': <1>}");
      expect(literal([1, 2].map((e) => e)), '(<1>, <2>)');
    });

    test('prints a RegExp as its pattern', () {
      expect(literal(RegExp('a.b')), '/a.b/');
    });

    test('prints the first 25 elements of a long or endless iterable', () {
      final longList = List.generate(30, (i) => i);
      expect(literal(longList), endsWith('<24>, ...]'));
      // reading item 27 would mean the formatter walks the whole iterable
      Iterable<int> guarded() sync* {
        yield* Iterable<int>.generate(26);
        throw StateError('read item 27');
      }

      expect(literal(guarded()), endsWith('<24>, ...)'));
    });

    test('prints a collection that contains itself', () {
      final list = <Object>[1];
      list.add(list);
      expect(literal(list), '[<1>, (recursive)]');
      final map = <String, Object>{};
      map['self'] = map;
      expect(literal(map), "{'self': (recursive)}");
    });

    test('escapes backslashes, so a line break and \\n differ', () {
      expect(literal('a\nb'), r"'a\nb'");
      expect(literal(r'a\nb'), r"'a\\nb'");
    });

    test('tells equal but distinct nested collections apart', () {
      expect(
        literal(
          _EqualIterable([
            _EqualIterable([1]),
          ]),
        ),
        '((<1>))',
      );
    });

    test('never throws, also when toString or iterating does', () {
      expect(literal(_StringBomb()), contains('_StringBomb'));
      expect(literal(_broken()), contains('broken iteration'));
    });

    test(
      'prints the same collection twice when it is not nested in itself',
      () {
        final inner = [1];
        expect(literal([inner, inner]), '[[<1>], [<1>]]');
      },
    );
  });

  test('a custom condition reads like a built-in one', () {
    // fractions print the same on the VM and the web, 14.0 doesn't
    _fails(
      const TextStyle(fontSize: 12.5),
      (it) => it.hasFontSize(14.25),
      clause: 'has fontSize that: equals <14.25>',
      actual: '<12.5>',
    );
  });

  testWidgets('a nullable prop selects without a null check', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Column(children: [Text('a', maxLines: 2), Text('b')]),
      ),
    );
    final maxLines = widgetProp('maxLines', (Text w) => w.maxLines);
    spot<Text>()
        .withWidgetProp(prop: maxLines, match: (it) => it.isGreaterThan(1))
        .existsOnce();
    spot<Text>()
        .withWidgetProp(prop: maxLines, match: (it) => it.isNull())
        .existsOnce();
  });
}

void _passes<T>(T? value, void Function(Expectation<T>) condition) {
  final failure = checkCondition(value, condition);
  expect(
    failure,
    isNull,
    reason:
        '${literal(value)} failed ${failure?.clause}, actual ${failure?.actual}',
  );
}

void _fails<T>(
  T? value,
  void Function(Expectation<T>) condition, {
  String? clause,
  String? actual,
}) {
  final failure = checkCondition(value, condition);
  expect(failure, isNotNull, reason: '${literal(value)} passed');
  if (clause != null) {
    expect(failure!.clause, clause);
  }
  if (actual != null) {
    expect(failure!.actual, actual);
  }
}

List<Map<String, int>> _nested() {
  return [
    {'a': 1},
  ];
}

int _throwBoom(Object? _) {
  throw StateError('boom');
}

extension on Expectation<TextStyle?> {
  void hasFontSize(double size) {
    has((s) => s.fontSize, 'fontSize').equals(size);
  }
}

Iterable<int> _broken([StateError? error]) sync* {
  yield 1;
  throw error ?? StateError('broken iteration');
}

class _StringBomb {
  @override
  String toString() => throw StateError('toString bomb');
}

/// Equal to any other [_EqualIterable] of the same length.
class _EqualIterable extends Iterable<Object> {
  _EqualIterable(this._elements);

  final List<Object> _elements;

  @override
  Iterator<Object> get iterator => _elements.iterator;

  @override
  bool operator ==(Object other) {
    return other is _EqualIterable &&
        other._elements.length == _elements.length;
  }

  @override
  int get hashCode => _elements.length;
}

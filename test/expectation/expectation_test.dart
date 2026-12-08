import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot/src/expectation/expectation.dart';

void main() {
  group('null', () {
    test('fails every condition with actual <null>', () {
      final failure = checkCondition<int?>(null, (it) => it.isGreaterThan(1));
      expect(failure?.clause, 'is greater than <1>');
      expect(failure?.actual, '<null>');
    });

    test('a nullable value can equal null', () {
      expect(checkCondition<int?>(null, (it) => it.equals(null)), isNull);
      expect(checkCondition<int?>(3, (it) => it.equals(null)), isNotNull);
    });

    test('isNull passes on null, also for a non-nullable type', () {
      // a prop of a non-nullable type has no value
      expect(checkCondition<int>(null, (it) => it.isNull()), isNull);
      expect(checkCondition<int>(3, (it) => it.isNull()), isNotNull);
    });

    test('conditions on a nullable type need no null check', () {
      expect(checkCondition<int?>(3, (it) => it.isGreaterThan(1)), isNull);
      expect(checkCondition<String?>('ab', (it) => it.startsWith('a')), isNull);
    });

    test('has fails on null instead of reading', () {
      final failure = checkCondition<TextStyle?>(
        null,
        (it) => it.has((s) => s.fontSize, 'fontSize').equals(14),
      );
      expect(failure?.clause, 'has fontSize');
      expect(failure?.actual, '<null>');
    });

    test('satisfies fails on null for a non-nullable type', () {
      final failure = checkCondition<int>(
        null,
        (it) => it.satisfies('is even', (v) => v.isEven),
      );
      expect(failure?.clause, 'is even');
      expect(failure?.actual, '<null>');
    });
  });

  test('isNotNull continues with the value', () {
    expect(checkCondition<int?>(3, (it) => it.isNotNull().equals(3)), isNull);
    expect(
      checkCondition<int?>(null, (it) => it.isNotNull().equals(3))?.clause,
      'is not null',
    );
  });

  test('cascaded conditions all have to pass, the first failure counts', () {
    void range(Expectation<int> it) {
      it
        ..isGreaterThan(1)
        ..isLessThan(5);
    }

    expect(describeCondition(range), [
      'is greater than <1>',
      'is less than <5>',
    ]);
    expect(checkCondition(3, range), isNull);
    expect(checkCondition(7, range)?.clause, 'is less than <5>');
    expect(checkCondition(7, range)?.actual, '<7>');
  });

  test('has names the nested value', () {
    void length(Expectation<String> it) {
      it.has((s) => s.length, 'length').equals(3);
    }

    expect(describeCondition(length), ['has length that: equals <3>']);
    final failure = checkCondition('Saved', length);
    expect(failure?.clause, 'has length that: equals <3>');
    expect(failure?.actual, '<5>');
  });

  test('a throwing getter fails with its stack trace', () {
    final failure = checkCondition<String>(
      'a',
      (it) => it.has<int>((_) => throw StateError('boom'), 'length').equals(1),
    );
    expect(failure?.clause, 'has length');
    expect(failure?.actual, 'Bad state: boom');
    expect(failure?.stackTrace, isNotNull);
  });

  test('isA continues with the type', () {
    expect(
      checkCondition<Object>('a', (it) => it.isA<String>().equals('a')),
      isNull,
    );
    expect(
      checkCondition<Object>(1, (it) => it.isA<String>().equals('a'))?.clause,
      'is a String',
    );
  });

  test('strings, iterables and collections', () {
    expect(
      checkCondition('Saved', (it) => it.matchesPattern(RegExp('S.*d'))),
      isNull,
    );
    expect(
      checkCondition('Saved', (it) => it.matchesPattern('Save')),
      isNotNull,
    );
    expect(
      checkCondition([1, 2], (it) => it.every((e) => e.isGreaterThan(0))),
      isNull,
    );
    expect(
      checkCondition([
        1,
        -2,
      ], (it) => it.every((e) => e.isGreaterThan(0)))?.clause,
      'every element is greater than <0>',
    );
    expect(checkCondition([1, 2], (it) => it.unorderedEquals([2, 1])), isNull);
    expect(checkCondition([1, 2], (it) => it.length.equals(2)), isNull);
    expect(checkCondition([1, 2], (it) => it.first.equals(1)), isNull);
    expect(
      checkCondition(<int>[], (it) => it.first.equals(1))?.clause,
      'has first',
    );
    final nested = [
      {'a': 1},
    ];
    final copy = [
      {'a': 1},
    ];
    expect(checkCondition<Object>(nested, (it) => it.deepEquals(copy)), isNull);
  });

  test('custom conditions read like built-in ones', () {
    final failure = checkCondition(
      const TextStyle(fontSize: 12),
      (it) => it.hasFontSize(14),
    );
    // doubles print without .0 on the web
    expect(failure?.clause, startsWith('has fontSize that: equals <14'));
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

extension on Expectation<TextStyle?> {
  void hasFontSize(double size) {
    has((s) => s.fontSize, 'fontSize').equals(size);
  }
}

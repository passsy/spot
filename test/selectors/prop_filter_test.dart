// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';

void main() {
  testWidgets('filter', (widgetTester) async {
    final verticalWrapSpot = spot<Wrap>().withDirection(Axis.vertical);

    expect(
      verticalWrapSpot.toString(),
      allOf([contains('prop "direction"'), contains('<Axis.vertical>')]),
    );

    final horizontalWrapSpot = spot<Wrap>().whereDirection(
      (it) => it.equals(Axis.horizontal),
    );

    expect(
      horizontalWrapSpot.toString(),
      allOf([contains('prop "direction"'), contains('<Axis.horizontal>')]),
    );
  });

  testWidgets('withWidgetProp filters with a condition', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          children: [Text('a', maxLines: 1), Text('b', maxLines: 3), Text('c')],
        ),
      ),
    );
    final maxLines = widgetProp('maxLines', (Text widget) => widget.maxLines);

    spot<Text>()
        .withWidgetProp(prop: maxLines, match: (it) => it.isGreaterThan(2))
        .existsOnce()
        .hasText('b');
    spot<Text>()
        .withWidgetProp(prop: maxLines, match: (it) => it.isNull())
        .existsOnce()
        .hasText('c');
    expect(
      spot<Text>()
          .withWidgetProp(prop: maxLines, match: (it) => it.equals(1))
          .toString(),
      contains("with prop 'maxLines'"),
    );
  });

  testWidgets('withElementProp filters with a condition', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Column(children: [Text('a'), Text('b')]),
      ),
    );
    final depth = elementProp('depth', (Element element) => element.depth);
    final depthOfA = spot<Text>().first().snapshot().discoveredElement!.depth;

    spot<Text>()
        .withElementProp(prop: depth, match: (it) => it.equals(depthOfA))
        .existsExactlyNTimes(2);
    spot<Text>()
        .withElementProp(prop: depth, match: (it) => it.isLessThan(0))
        .doesNotExist();
  });

  group('selector description', () {
    testWidgets('joins the clauses of a condition with and', (tester) async {
      final maxLines = widgetProp('maxLines', (Text w) => w.maxLines);
      final selector = spot<Text>().withWidgetProp(
        prop: maxLines,
        match: (it) {
          it
            ..isGreaterThan(1)
            ..isLessThan(5);
        },
      );
      expect(
        selector.toString(),
        contains(
          "with prop 'maxLines' that: is greater than <1> and is less than <5>",
        ),
      );
    });

    testWidgets('omits that: for a condition without clauses', (tester) async {
      final maxLines = widgetProp('maxLines', (Text w) => w.maxLines);
      final selector = spot<Text>().withWidgetProp(
        prop: maxLines,
        match: (it) {},
      );
      expect(selector.toString(), contains("with prop 'maxLines'"));
      expect(selector.toString(), isNot(contains('that:')));
    });
  });

  testWidgets('an iterable that throws while iterating does not match', (
    tester,
  ) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          children: [
            _Values(_brokenValues()),
            _Values(const [1, 2]),
          ],
        ),
      ),
    );
    final values = widgetProp('values', (_Values w) => w.values);
    spot<_Values>()
        .withWidgetProp(
          prop: values,
          match: (it) => it.every((e) => e.isGreaterThan(0)),
        )
        .existsOnce();
  });

  testWidgets('a matcher runs a passing condition once', (tester) async {
    timeline.mode = TimelineMode.off;
    await tester.pumpWidget(
      Directionality(textDirection: TextDirection.ltr, child: Text('a')),
    );
    final data = widgetProp('data', (Text w) => w.data);
    var calls = 0;
    spot<Text>().existsOnce().hasWidgetProp(
      prop: data,
      match: (it) {
        calls++;
        it.equals('a');
      },
    );
    expect(calls, 1);
  });

  testWidgets('a condition that throws does not match', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Column(children: [Text('a'), Text('b')]),
      ),
    );
    final data = widgetProp('data', (Text w) => w.data);
    spot<Text>()
        .withWidgetProp(
          prop: data,
          match: (it) => it.satisfies('is fine', (_) => throw StateError('x')),
        )
        .doesNotExist();
  });

  testWidgets('a null prop value only matches a null condition', (
    tester,
  ) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Column(children: [Text('a', maxLines: 2), Text('b')]),
      ),
    );
    final maxLines = widgetProp('maxLines', (Text w) => w.maxLines);
    spot<Text>()
        .withWidgetProp(prop: maxLines, match: (it) => it.isGreaterThan(0))
        .existsOnce()
        .hasText('a');
    spot<Text>()
        .withWidgetProp(prop: maxLines, match: (it) => it.isNull())
        .existsOnce()
        .hasText('b');
    spot<Text>()
        .withWidgetProp<int?>(prop: maxLines, match: (it) => it.equals(null))
        .existsOnce()
        .hasText('b');
  });
}

class _Values extends StatelessWidget {
  const _Values(this.values);

  final Iterable<int> values;

  @override
  Widget build(BuildContext context) {
    return const SizedBox();
  }
}

Iterable<int> _brokenValues() sync* {
  yield 1;
  throw StateError('broken iteration');
}

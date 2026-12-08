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

  testWidgets('withWidgetProp filters with a checks condition', (tester) async {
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

  testWidgets('withElementProp filters with a checks condition', (
    tester,
  ) async {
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
}

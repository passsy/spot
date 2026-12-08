import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';

import '../util/test_app.dart';

void main() {
  testWidgets('atPosition finds widgets on hit-test path', (tester) async {
    await tester.pumpWidget(
      const TestApp(
        home: Center(
          child: SizedBox(
            width: 100,
            height: 100,
            child: ColoredBox(key: ValueKey('target'), color: _green),
          ),
        ),
      ),
    );

    spot<ColoredBox>()
        .atPosition(const Offset(400, 300))
        .withKey(const ValueKey('target'))
        .existsOnce();
    spot<SizedBox>().atPosition(const Offset(400, 300)).existsOnce();
  });

  testWidgets('spotAtPosition finds all widgets on hit-test path', (
    tester,
  ) async {
    await tester.pumpWidget(
      const TestApp(
        home: Center(
          child: SizedBox(
            width: 100,
            height: 100,
            child: ColoredBox(key: ValueKey('target'), color: _green),
          ),
        ),
      ),
    );

    final widgetsAtPosition = spotAtPosition(const Offset(400, 300));
    widgetsAtPosition.existsAtLeastNTimes(2);
    widgetsAtPosition
        .whereWidget(
          (widget) => widget.key == const ValueKey('target'),
          description: 'target widget',
        )
        .existsOnce();
  });

  testWidgets('atPosition filters typed selectors', (tester) async {
    await tester.pumpWidget(
      const TestApp(
        home: Row(
          children: [
            SizedBox(
              width: 100,
              height: 100,
              child: ColoredBox(key: ValueKey('blue'), color: _blue),
            ),
            SizedBox(
              width: 100,
              height: 100,
              child: ColoredBox(key: ValueKey('green'), color: _green),
            ),
          ],
        ),
      ),
    );

    final selector = spot<ColoredBox>()
        .withKey(const ValueKey('green'))
        .atPosition(const Offset(150, 300));
    selector.existsOnce();
    final box = selector.snapshotWidget();
    expect(box.color, _green);
  });

  testWidgets('atPosition preserves tree order', (tester) async {
    await tester.pumpWidget(
      const TestApp(
        home: Center(
          child: SizedBox(
            key: ValueKey('outer'),
            width: 100,
            height: 100,
            child: SizedBox(
              key: ValueKey('inner'),
              width: 100,
              height: 100,
              child: ColoredBox(color: _green),
            ),
          ),
        ),
      ),
    );

    final boxes = spot<SizedBox>()
        .atPosition(const Offset(400, 300))
        .snapshot()
        .discoveredWidgets;

    expect(boxes.map((it) => it.key), [
      const ValueKey('outer'),
      const ValueKey('inner'),
    ]);
  });

  testWidgets('withParent keeps the order from atPosition', (tester) async {
    await tester.pumpWidget(
      const TestApp(
        home: Center(
          child: SizedBox(
            key: ValueKey('outer'),
            width: 100,
            height: 100,
            child: SizedBox(
              key: ValueKey('inner'),
              width: 100,
              height: 100,
              child: ColoredBox(color: _green),
            ),
          ),
        ),
      ),
    );

    final firstBox = spot<SizedBox>()
        .atPosition(const Offset(400, 300))
        .withParent(spot<Center>())
        .first()
        .snapshotWidget();

    expect(firstBox.key, const ValueKey('outer'));
  });

  testWidgets('atPosition returns no widgets outside the view', (tester) async {
    await tester.pumpWidget(const TestApp(home: ColoredBox(color: _green)));

    spot<ColoredBox>().atPosition(const Offset(-1, -1)).doesNotExist();
  });
}

const _green = Color(0xFF4CAF50);
const _blue = Color(0xFF2196F3);

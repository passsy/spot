// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> pumpTiles(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Material(
          child: Column(
            children: [
              ExpansionTile(
                title: Text('General'),
                initiallyExpanded: true,
                children: [
                  // a nested tile has its own state
                  ExpansionTile(
                    title: Text('Nested'),
                    children: [Text('Deep')],
                  ),
                ],
              ),
              ExpansionTile(title: Text('Advanced'), children: [Text('Debug')]),
              ExpansionTile(
                title: Text('Locked'),
                enabled: false,
                children: [Text('Secret')],
              ),
            ],
          ),
        ),
      ),
    );
  }

  final general = spot<ExpansionTile>(children: [spotText('General')]);
  final advanced = spot<ExpansionTile>(children: [spotText('Advanced')]);
  final locked = spot<ExpansionTile>(children: [spotText('Locked')]);

  testWidgets('filters expansion tiles by state', (tester) async {
    await pumpTiles(tester);

    spot<ExpansionTile>().withExpanded(true).spotText('General').existsOnce();
    spot<ExpansionTile>().withExpanded(false).existsExactlyNTimes(3);
    spot<ExpansionTile>().withEnabled(false).spotText('Locked').existsOnce();
    spot<ExpansionTile>().withEnabled(true).existsExactlyNTimes(3);
  });

  testWidgets('asserts expansion tile state', (tester) async {
    await pumpTiles(tester);

    general.existsOnce().isExpanded().isEnabled();
    spot<ExpansionTile>().withExpanded(false).spotText('Nested').existsOnce();
    advanced.existsOnce().isCollapsed().isEnabled();
    locked.existsOnce().isCollapsed().isDisabled();
  });

  testWidgets('expands on tap', (tester) async {
    await pumpTiles(tester);
    spotText('Debug').doesNotExist();

    await act.tap(spotText('Advanced'));
    await tester.pumpAndSettle();
    advanced.existsOnce().isExpanded();
    spotText('Debug').existsOnce();

    await act.tap(spotText('Advanced'));
    await tester.pumpAndSettle();
    advanced.existsOnce().isCollapsed();
  });

  testWidgets('follows its controller', (tester) async {
    final controller = ExpansibleController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: ExpansionTile(
            controller: controller,
            title: const Text('Controlled'),
            children: const [Text('Body')],
          ),
        ),
      ),
    );

    spot<ExpansionTile>().existsOnce().isCollapsed();
    controller.expand();
    await tester.pumpAndSettle();
    spot<ExpansionTile>().existsOnce().isExpanded();
  });

  testWidgets('names the expanded state in the failure', (tester) async {
    await pumpTiles(tester);

    expect(
      () => advanced.existsOnce().isExpanded(),
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: Element of ExpansionTile with prop "
              "'expanded' that: is true, actual: <false>",
        ),
      ),
    );
  });
}

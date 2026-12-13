// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> pumpTiles(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Column(
            children: [
              SwitchListTile(
                value: true,
                onChanged: (_) {},
                title: const Text('Dark mode'),
              ),
              const SwitchListTile(
                value: false,
                onChanged: null,
                title: Text('Airplane mode'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('filters tiles by value and enabled', (tester) async {
    await pumpTiles(tester);

    spot<SwitchListTile>().withValue(true).spotText('Dark mode').existsOnce();
    spot<SwitchListTile>().withValue(false).existsOnce().isDisabled();
    spot<SwitchListTile>().withEnabled(true).existsOnce().isOn();
    spot<SwitchListTile>().withEnabled(false).existsOnce().isOff();
    spot<SwitchListTile>().withValue(true).withEnabled(false).doesNotExist();
  });

  testWidgets('asserts and reads tile state', (tester) async {
    await pumpTiles(tester);

    final dark = spot<SwitchListTile>(
      children: [spotText('Dark mode')],
    ).existsOnce();
    dark.hasValue(true).isOn().isEnabled();
    expect(dark.getValue(), isTrue);

    final airplane = spot<SwitchListTile>(
      children: [spotText('Airplane mode')],
    ).existsOnce();
    airplane.hasValue(false).isOff().isDisabled();
    expect(airplane.getValue(), isFalse);
  });

  testWidgets('names the value in the failure', (tester) async {
    await pumpTiles(tester);

    expect(
      () => spot<SwitchListTile>().withEnabled(false).existsOnce().isOn(),
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: SwitchListTile with prop 'value' that: "
              'equals <true>, actual: <false>',
        ),
      ),
    );
  });
}

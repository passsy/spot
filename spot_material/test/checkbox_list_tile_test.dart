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
              CheckboxListTile(
                value: true,
                onChanged: (_) {},
                title: const Text('Wi-Fi'),
              ),
              CheckboxListTile(
                value: false,
                enabled: false,
                onChanged: (_) {},
                title: const Text('Bluetooth'),
              ),
              const CheckboxListTile(
                value: null,
                tristate: true,
                onChanged: null,
                title: Text('All'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('filters tiles by checked, indeterminate and enabled', (
    tester,
  ) async {
    await pumpTiles(tester);

    spot<CheckboxListTile>().withChecked(true).spotText('Wi-Fi').existsOnce();
    spot<CheckboxListTile>()
        .withChecked(false)
        .spotText('Bluetooth')
        .existsOnce();
    spot<CheckboxListTile>()
        .withIndeterminate(true)
        .spotText('All')
        .existsOnce();
    spot<CheckboxListTile>().withIndeterminate(false).existsExactlyNTimes(2);
    // enabled: false wins over onChanged, no onChanged disables
    spot<CheckboxListTile>().withEnabled(true).spotText('Wi-Fi').existsOnce();
    spot<CheckboxListTile>().withEnabled(false).existsExactlyNTimes(2);
  });

  testWidgets('asserts and reads tile state', (tester) async {
    await pumpTiles(tester);

    final wifi = spot<CheckboxListTile>(
      children: [spotText('Wi-Fi')],
    ).existsOnce();
    wifi.isChecked().isEnabled();
    expect(wifi.getValue(), isTrue);

    final bluetooth = spot<CheckboxListTile>(
      children: [spotText('Bluetooth')],
    ).existsOnce();
    bluetooth.isNotChecked().isDisabled();
    expect(bluetooth.getValue(), isFalse);

    final all = spot<CheckboxListTile>(
      children: [spotText('All')],
    ).existsOnce();
    all.isIndeterminate().isDisabled();
    expect(all.getValue(), isNull);
  });

  testWidgets('names the enabled state in the failure', (tester) async {
    await pumpTiles(tester);

    expect(
      () {
        spot<CheckboxListTile>().withChecked(false).existsOnce().isEnabled();
      },
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: CheckboxListTile with prop 'enabled' that: "
              'is true, actual: <false>',
        ),
      ),
    );
  });
}

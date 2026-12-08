// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> pumpSwitches(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Column(
            children: [
              Switch(value: true, onChanged: (_) {}),
              const Switch(value: false, onChanged: null),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('filters switches by value and enabled', (tester) async {
    await pumpSwitches(tester);

    spot<Switch>().withValue(true).existsOnce().isEnabled();
    spot<Switch>().withValue(false).existsOnce().isDisabled();
    spot<Switch>().withEnabled(true).existsOnce().isOn();
    spot<Switch>().withEnabled(false).existsOnce().isOff();
    spot<Switch>().withValue(true).withEnabled(false).doesNotExist();
  });

  testWidgets('asserts and reads switch state', (tester) async {
    await pumpSwitches(tester);

    final on = spot<Switch>().withValue(true).existsOnce();
    on.hasValue(true).isOn().isEnabled();
    expect(on.getValue(), isTrue);

    final off = spot<Switch>().withValue(false).existsOnce();
    off.hasValue(false).isOff().isDisabled();
    expect(off.getValue(), isFalse);
  });

  testWidgets('names the value in the failure', (tester) async {
    await pumpSwitches(tester);

    expect(
      () => spot<Switch>().withEnabled(false).existsOnce().isOn(),
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: Switch with prop 'value' that: "
              'equals <true>, actual: <false>',
        ),
      ),
    );
  });
}

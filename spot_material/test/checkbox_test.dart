// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> pumpCheckboxes(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Column(
            children: [
              Checkbox(value: true, onChanged: (_) {}),
              const Checkbox(value: false, onChanged: null),
              Checkbox(value: null, tristate: true, onChanged: (_) {}),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('filters checkboxes by checked, indeterminate and enabled', (
    tester,
  ) async {
    await pumpCheckboxes(tester);

    spot<Checkbox>().withChecked(true).existsOnce().isEnabled();
    spot<Checkbox>().withChecked(false).existsOnce().isDisabled();
    spot<Checkbox>().withIndeterminate(true).existsOnce().isEnabled();
    spot<Checkbox>().withIndeterminate(false).existsExactlyNTimes(2);
    spot<Checkbox>().withEnabled(true).existsExactlyNTimes(2);
    spot<Checkbox>().withEnabled(false).existsOnce().isNotChecked();
  });

  testWidgets('asserts and reads checkbox state', (tester) async {
    await pumpCheckboxes(tester);

    final checked = spot<Checkbox>().withChecked(true).existsOnce();
    checked.isChecked().isEnabled();
    expect(checked.getValue(), isTrue);

    final unchecked = spot<Checkbox>().withChecked(false).existsOnce();
    unchecked.isNotChecked().isDisabled();
    expect(unchecked.getValue(), isFalse);

    final mixed = spot<Checkbox>().withIndeterminate(true).existsOnce();
    mixed.isIndeterminate();
    expect(mixed.getValue(), isNull);
  });

  testWidgets('names the value in the failure', (tester) async {
    await pumpCheckboxes(tester);

    expect(
      () => spot<Checkbox>().withEnabled(false).existsOnce().isChecked(),
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: Checkbox with prop 'value' that: "
              'is true, actual: <false>',
        ),
      ),
    );
  });
}

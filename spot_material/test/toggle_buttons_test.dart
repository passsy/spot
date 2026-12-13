// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> pumpButtons(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Column(
            children: [
              ToggleButtons(
                isSelected: const [true, false, false],
                onPressed: (_) {},
                children: const [
                  Icon(Icons.format_bold),
                  Icon(Icons.format_italic),
                  Icon(Icons.format_underline),
                ],
              ),
              ToggleButtons(
                isSelected: const [false, true],
                children: const [
                  Icon(Icons.format_align_left),
                  Icon(Icons.format_align_right),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('filters toggle buttons by selection and enabled', (
    tester,
  ) async {
    await pumpButtons(tester);

    spot<ToggleButtons>()
        .withSelected([true, false, false])
        .existsOnce()
        .isEnabled();
    spot<ToggleButtons>()
        .whereSelected((it) => it.length.equals(2))
        .existsOnce()
        .isDisabled();
    spot<ToggleButtons>().withEnabled(true).existsOnce().hasSelected([
      true,
      false,
      false,
    ]);
    spot<ToggleButtons>().withEnabled(false).existsOnce();
    spot<ToggleButtons>().withSelected([true, true, false]).doesNotExist();
  });

  testWidgets('asserts and reads the selection', (tester) async {
    await pumpButtons(tester);

    final format = spot<ToggleButtons>().withEnabled(true).existsOnce();
    format
        .hasSelected([true, false, false])
        .hasSelectedWhere((it) => it.first.isTrue())
        .isEnabled();
    expect(format.getSelected(), [true, false, false]);

    final align = spot<ToggleButtons>().withEnabled(false).existsOnce();
    align.hasSelected([false, true]).isDisabled();
    expect(align.getSelected(), [false, true]);
  });

  testWidgets('names the enabled state in the failure', (tester) async {
    await pumpButtons(tester);

    expect(
      () {
        spot<ToggleButtons>()
            .withSelected([false, true])
            .existsOnce()
            .isEnabled();
      },
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: ToggleButtons with prop 'enabled' that: "
              'is true, actual: <false>',
        ),
      ),
    );
  });
}

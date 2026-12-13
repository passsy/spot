// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> pumpTooltips(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            Tooltip(
              message: 'Delete',
              triggerMode: TooltipTriggerMode.longPress,
              waitDuration: Duration(seconds: 1),
              showDuration: Duration(seconds: 3),
              child: SizedBox(),
            ),
            Tooltip(
              richMessage: TextSpan(
                text: 'Rich ',
                children: [TextSpan(text: 'message')],
              ),
              child: SizedBox(),
            ),
          ],
        ),
      ),
    );
  }

  testWidgets('filters tooltips by message and trigger mode', (tester) async {
    await pumpTooltips(tester);

    spot<Tooltip>().withMessage('Delete').existsOnce();
    spot<Tooltip>().withMessage('Rich message').existsOnce();
    spot<Tooltip>().whereMessage((it) => it.startsWith('Rich')).existsOnce();
    spot<Tooltip>().withMessage('Edit').doesNotExist();
    spot<Tooltip>()
        .withTriggerMode(TooltipTriggerMode.longPress)
        .existsOnce()
        .hasMessage('Delete');
  });

  testWidgets('asserts and reads tooltip props', (tester) async {
    await pumpTooltips(tester);

    final delete = spot<Tooltip>().withMessage('Delete').existsOnce();
    delete
        .hasMessage('Delete')
        .hasMessageWhere((it) => it.contains('Del'))
        .hasTriggerMode(TooltipTriggerMode.longPress)
        .hasWaitDuration(const Duration(seconds: 1))
        .hasWaitDurationWhere((it) => it.isLessThan(const Duration(seconds: 2)))
        .hasShowDuration(const Duration(seconds: 3))
        .hasShowDurationWhere((it) => it.isGreaterThan(Duration.zero));
    expect(delete.getMessage(), 'Delete');

    final rich = spot<Tooltip>().withMessage('Rich message').existsOnce();
    rich.hasTriggerMode(null).hasWaitDuration(null);
  });

  testWidgets('names the message in the failure', (tester) async {
    await pumpTooltips(tester);

    expect(
      () =>
          spot<Tooltip>().withMessage('Delete').existsOnce().hasMessage('Edit'),
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: Tooltip with prop 'message' that: "
              "equals 'Edit', actual: 'Delete'",
        ),
      ),
    );
  });
}

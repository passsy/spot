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
              PopupMenuButton<String>(
                tooltip: 'Sort',
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'name', child: Text('Name')),
                ],
              ),
              PopupMenuButton<String>(
                enabled: false,
                itemBuilder: (_) => const [],
              ),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('filters popup menu buttons', (tester) async {
    await pumpButtons(tester);

    final buttons = spot<PopupMenuButton<String>>();
    buttons.withEnabled(true).existsOnce().hasTooltip('Sort');
    buttons.withEnabled(false).existsOnce().hasTooltip('Show menu');
    buttons.withTooltip('Sort').existsOnce().isEnabled();
    buttons.withTooltip('Show menu').existsOnce().isDisabled();
    buttons.whereTooltip((it) => it.startsWith('So')).existsOnce();
  });

  testWidgets('asserts and reads popup menu button props', (tester) async {
    await pumpButtons(tester);

    final sort = spot<PopupMenuButton<String>>().withTooltip('Sort');
    sort.existsOnce().isEnabled().hasTooltipWhere((it) => it.contains('or'));
    expect(sort.existsOnce().getTooltip(), 'Sort');

    final disabled = spot<PopupMenuButton<String>>()
        .withEnabled(false)
        .existsOnce();
    disabled.isDisabled();
    expect(disabled.getTooltip(), 'Show menu');
  });

  testWidgets('names the tooltip in the failure', (tester) async {
    await pumpButtons(tester);

    expect(
      () => spot<PopupMenuButton<String>>()
          .withEnabled(true)
          .existsOnce()
          .hasTooltip('Filter'),
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          'Failed to match widget: Element of PopupMenuButton<String> with '
              "prop 'tooltip' that: equals 'Filter', actual: 'Sort'",
        ),
      ),
    );
  });
}

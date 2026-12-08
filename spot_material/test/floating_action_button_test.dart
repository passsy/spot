// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> pumpFabs(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            FloatingActionButton(
              heroTag: 'add',
              onPressed: () {},
              tooltip: 'Increment',
              child: const Icon(Icons.add),
            ),
            const FloatingActionButton.extended(
              heroTag: 'compose',
              onPressed: null,
              tooltip: 'Compose mail',
              icon: Icon(Icons.edit),
              label: Text('Compose'),
            ),
          ],
        ),
      ),
    );
  }

  testWidgets('filters floating action buttons by state, tooltip and extent', (
    tester,
  ) async {
    await pumpFabs(tester);

    spot<FloatingActionButton>()
        .withEnabled(true)
        .existsOnce()
        .hasTooltip('Increment');
    spot<FloatingActionButton>()
        .withEnabled(false)
        .existsOnce()
        .hasTooltip('Compose mail');
    spot<FloatingActionButton>().withTooltip('Increment').existsOnce();
    spot<FloatingActionButton>()
        .whereTooltip((it) => it.startsWith('Compose'))
        .existsOnce();
    spot<FloatingActionButton>().withTooltip('Delete').doesNotExist();
    spot<FloatingActionButton>()
        .withExtended(true)
        .existsOnce()
        .hasTooltip('Compose mail');
    spot<FloatingActionButton>()
        .withExtended(false)
        .existsOnce()
        .hasTooltip('Increment');
  });

  testWidgets('asserts and reads floating action button props', (tester) async {
    await pumpFabs(tester);

    final add = spot<FloatingActionButton>()
        .withTooltip('Increment')
        .existsOnce();
    add
        .isEnabled()
        .isNotExtended()
        .hasTooltip('Increment')
        .hasTooltipWhere((it) => it.endsWith('ment'));
    expect(add.getTooltip(), 'Increment');

    spot<FloatingActionButton>()
        .withTooltip('Compose mail')
        .existsOnce()
        .isDisabled()
        .isExtended();
  });

  testWidgets('names the extended state in the failure', (tester) async {
    await pumpFabs(tester);

    expect(
      () => spot<FloatingActionButton>()
          .withTooltip('Increment')
          .existsOnce()
          .isExtended(),
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: FloatingActionButton with prop "
              "'isExtended' that: is true, actual: <false>",
        ),
      ),
    );
  });
}

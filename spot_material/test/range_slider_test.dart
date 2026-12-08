// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> pumpSliders(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Column(
            children: [
              RangeSlider(
                values: const RangeValues(20, 80),
                max: 100,
                divisions: 10,
                labels: const RangeLabels('20', '80'),
                onChanged: (_) {},
              ),
              RangeSlider(
                values: const RangeValues(0.25, 0.75),
                onChanged: null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('filters range sliders by values, labels and enabled', (
    tester,
  ) async {
    await pumpSliders(tester);

    spot<RangeSlider>().withValues(const RangeValues(20, 80)).existsOnce();
    spot<RangeSlider>()
        .whereValues((it) => it.has((v) => v.end, 'end').isLessThan(1))
        .existsOnce()
        .isDisabled();
    spot<RangeSlider>()
        .withLabels(const RangeLabels('20', '80'))
        .existsOnce()
        .isEnabled();
    spot<RangeSlider>()
        .withEnabled(true)
        .existsOnce()
        .hasValues(const RangeValues(20, 80));
    spot<RangeSlider>().withEnabled(false).existsOnce().hasLabels(null);
    spot<RangeSlider>().withValues(const RangeValues(20, 90)).doesNotExist();
  });

  testWidgets('asserts and reads range slider props', (tester) async {
    await pumpSliders(tester);

    final price = spot<RangeSlider>().withEnabled(true).existsOnce();
    price
        .hasValues(const RangeValues(20, 80))
        .hasValuesWhere((it) => it.has((v) => v.start, 'start').equals(20))
        .hasMin(0)
        .hasMax(100)
        .hasDivisions(10)
        .hasLabels(const RangeLabels('20', '80'))
        .isEnabled();
    expect(price.getValues(), const RangeValues(20, 80));
    expect(price.getLabels(), const RangeLabels('20', '80'));

    final disabled = spot<RangeSlider>().withEnabled(false).existsOnce();
    disabled.hasDivisions(null).hasLabels(null).hasMax(1).isDisabled();
    expect(disabled.getLabels(), isNull);
  });

  testWidgets('names the divisions in the failure', (tester) async {
    await pumpSliders(tester);

    expect(
      () {
        spot<RangeSlider>().withEnabled(true).existsOnce().hasDivisions(5);
      },
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: RangeSlider with prop 'divisions' that: "
              'equals <5>, actual: <10>',
        ),
      ),
    );
  });
}

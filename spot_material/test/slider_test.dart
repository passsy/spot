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
              Slider(
                value: 4,
                max: 10,
                divisions: 10,
                label: 'Volume 4',
                onChanged: (_) {},
              ),
              const Slider(value: 0.5, onChanged: null),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('filters sliders by value, label and enabled', (tester) async {
    await pumpSliders(tester);

    spot<Slider>().withValue(4).existsOnce().hasLabel('Volume 4');
    spot<Slider>().whereValue((it) => it.isLessThan(1)).existsOnce();
    spot<Slider>().withLabel('Volume 4').existsOnce().hasValue(4);
    spot<Slider>().withEnabled(true).existsOnce().hasValue(4);
    spot<Slider>().withEnabled(false).existsOnce().hasValue(0.5);
    spot<Slider>().withValue(3).doesNotExist();
  });

  testWidgets('asserts and reads slider props', (tester) async {
    await pumpSliders(tester);

    final volume = spot<Slider>().withLabel('Volume 4').existsOnce();
    volume
        .hasValue(4)
        .hasValueWhere((it) => it.isGreaterThan(3))
        .hasMin(0)
        .hasMax(10)
        .hasDivisions(10)
        .hasLabel('Volume 4')
        .isEnabled();
    expect(volume.getValue(), 4);
    expect(volume.getLabel(), 'Volume 4');

    final disabled = spot<Slider>().withEnabled(false).existsOnce();
    disabled.hasDivisions(null).hasLabel(null).hasMax(1).isDisabled();
    expect(disabled.getLabel(), isNull);
  });

  testWidgets('names the label in the failure', (tester) async {
    await pumpSliders(tester);

    expect(
      () => spot<Slider>().withEnabled(true).existsOnce().hasLabel('Volume 5'),
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: Slider with prop 'label' that: "
              "equals 'Volume 5', actual: 'Volume 4'",
        ),
      ),
    );
  });
}

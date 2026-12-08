// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> pumpRadios(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Column(
            children: [
              RadioGroup<String>(
                groupValue: 'apple',
                onChanged: (_) {},
                child: const Column(
                  children: [
                    Radio<String>(value: 'apple'),
                    Radio<String>(value: 'pear'),
                    Radio<String>(value: 'plum', enabled: false),
                  ],
                ),
              ),
              // The deprecated API, still in use, without a RadioGroup
              const Radio<String>(
                value: 'kiwi',
                // ignore: deprecated_member_use
                groupValue: 'kiwi',
              ),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('filters radios by value, selected and enabled', (tester) async {
    await pumpRadios(tester);

    spot<Radio<String>>().withValue('apple').existsOnce().isSelected();
    spot<Radio<String>>()
        .whereValue((it) => it.startsWith('p'))
        .existsExactlyNTimes(2);
    spot<Radio<String>>().withSelected(true).existsExactlyNTimes(2);
    spot<Radio<String>>().withSelected(false).existsExactlyNTimes(2);
    spot<Radio<String>>().withEnabled(true).existsExactlyNTimes(2);
    spot<Radio<String>>()
        .withEnabled(false)
        .withSelected(true)
        .existsOnce()
        .hasValue('kiwi');
  });

  testWidgets('asserts and reads radio state', (tester) async {
    await pumpRadios(tester);

    final apple = spot<Radio<String>>().withValue('apple').existsOnce();
    apple
        .hasValue('apple')
        .hasValueWhere((it) => it.startsWith('a'))
        .isSelected()
        .isEnabled();
    expect(apple.getValue(), 'apple');

    spot<Radio<String>>()
        .withValue('pear')
        .existsOnce()
        .isNotSelected()
        .isEnabled();
    spot<Radio<String>>()
        .withValue('plum')
        .existsOnce()
        .isNotSelected()
        .isDisabled();
    spot<Radio<String>>()
        .withValue('kiwi')
        .existsOnce()
        .isSelected()
        .isDisabled();
  });

  testWidgets('follows the group value when it changes', (tester) async {
    String? fruit = 'apple';
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: StatefulBuilder(
            builder: (context, setState) {
              return RadioGroup<String>(
                groupValue: fruit,
                onChanged: (value) => setState(() => fruit = value),
                child: const Column(
                  children: [
                    Radio<String>(value: 'apple'),
                    Radio<String>(value: 'pear'),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
    spot<Radio<String>>().withSelected(true).existsOnce().hasValue('apple');

    await act.tap(spot<Radio<String>>().withValue('pear'));
    spot<Radio<String>>().withSelected(true).existsOnce().hasValue('pear');
  });

  testWidgets('names the selected state in the failure', (tester) async {
    await pumpRadios(tester);

    expect(
      () {
        spot<Radio<String>>().withValue('pear').existsOnce().isSelected();
      },
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: Element of Radio<String> with prop "
              "'selected' that: is true, actual: <false>",
        ),
      ),
    );
  });
}

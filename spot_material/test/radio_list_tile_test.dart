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
              RadioGroup<String>(
                groupValue: 'apple',
                onChanged: (_) {},
                child: const Column(
                  children: [
                    RadioListTile<String>(value: 'apple', title: Text('Apple')),
                    // selected only highlights the tile
                    RadioListTile<String>(
                      value: 'pear',
                      selected: true,
                      title: Text('Pear'),
                    ),
                    RadioListTile<String>(
                      value: 'plum',
                      enabled: false,
                      title: Text('Plum'),
                    ),
                  ],
                ),
              ),
              // The deprecated API, still in use, without a RadioGroup
              const RadioListTile<String>(
                value: 'kiwi',
                // ignore: deprecated_member_use
                groupValue: 'kiwi',
                title: Text('Kiwi'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('filters tiles by value, selected and enabled', (tester) async {
    await pumpTiles(tester);

    spot<RadioListTile<String>>()
        .withValue('apple')
        .spotText('Apple')
        .existsOnce();
    spot<RadioListTile<String>>()
        .whereValue((it) => it.startsWith('p'))
        .existsExactlyNTimes(2);
    spot<RadioListTile<String>>().withSelected(true).existsExactlyNTimes(2);
    spot<RadioListTile<String>>().withSelected(false).existsExactlyNTimes(2);
    spot<RadioListTile<String>>().withEnabled(true).existsExactlyNTimes(2);
    spot<RadioListTile<String>>()
        .withEnabled(false)
        .withSelected(true)
        .existsOnce()
        .hasValue('kiwi');
  });

  testWidgets('asserts and reads tile state', (tester) async {
    await pumpTiles(tester);

    final apple = spot<RadioListTile<String>>(
      children: [spotText('Apple')],
    ).existsOnce();
    apple
        .hasValue('apple')
        .hasValueWhere((it) => it.startsWith('a'))
        .isSelected()
        .isEnabled();
    expect(apple.getValue(), 'apple');

    spot<RadioListTile<String>>(
      children: [spotText('Pear')],
    ).existsOnce().isNotSelected().isEnabled();
    spot<RadioListTile<String>>(
      children: [spotText('Plum')],
    ).existsOnce().isNotSelected().isDisabled();
    spot<RadioListTile<String>>(
      children: [spotText('Kiwi')],
    ).existsOnce().isSelected().isDisabled();
  });

  testWidgets('names the selected state in the failure', (tester) async {
    await pumpTiles(tester);

    expect(
      () {
        spot<RadioListTile<String>>()
            .withValue('pear')
            .existsOnce()
            .isSelected();
      },
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: Element of RadioListTile<String> with prop "
              "'selected' that: is true, actual: <false>",
        ),
      ),
    );
  });
}

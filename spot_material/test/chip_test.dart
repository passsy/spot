// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> pumpChips(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Wrap(
            children: [
              Chip(label: const Text('Removable'), onDeleted: () {}),
              const Chip(label: Text('Fixed')),
              ActionChip(label: const Text('Share'), onPressed: () {}),
              const ActionChip(label: Text('Print')),
              ChoiceChip(
                label: const Text('Small'),
                selected: true,
                onSelected: (_) {},
              ),
              const ChoiceChip(label: Text('Large'), selected: false),
              FilterChip(
                label: const Text('Vegan'),
                selected: true,
                onSelected: (_) {},
                onDeleted: () {},
              ),
              // Disabled: the delete button shows but ignores taps.
              FilterChip(
                label: const Text('Spicy'),
                onSelected: null,
                onDeleted: () {},
              ),
              InputChip(
                label: const Text('Ada'),
                selected: true,
                onDeleted: () {},
              ),
              InputChip(label: const Text('Grace'), onPressed: () {}),
              InputChip(
                label: const Text('Linus'),
                isEnabled: false,
                onDeleted: () {},
              ),
              const InputChip(label: Text('Alan')),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('Chip', (tester) async {
    await pumpChips(tester);

    spot<Chip>()
        .withDeletable(true)
        .withChild(spotText('Removable'))
        .existsOnce()
        .isDeletable();
    spot<Chip>()
        .withDeletable(false)
        .withChild(spotText('Fixed'))
        .existsOnce()
        .isNotDeletable();
  });

  testWidgets('ActionChip', (tester) async {
    await pumpChips(tester);

    spot<ActionChip>(
      children: [spotText('Share')],
    ).withEnabled(true).existsOnce().isEnabled();
    spot<ActionChip>(
      children: [spotText('Print')],
    ).withEnabled(false).existsOnce().isDisabled();
  });

  testWidgets('ChoiceChip', (tester) async {
    await pumpChips(tester);

    spot<ChoiceChip>()
        .withSelected(true)
        .withEnabled(true)
        .withChild(spotText('Small'))
        .existsOnce()
        .isSelected()
        .isEnabled();
    spot<ChoiceChip>()
        .withSelected(false)
        .withEnabled(false)
        .withChild(spotText('Large'))
        .existsOnce()
        .isNotSelected()
        .isDisabled();
    spot<ChoiceChip>().withSelected(true).withEnabled(false).doesNotExist();
  });

  testWidgets('FilterChip', (tester) async {
    await pumpChips(tester);

    spot<FilterChip>(children: [spotText('Vegan')])
        .withSelected(true)
        .withEnabled(true)
        .withDeletable(true)
        .existsOnce()
        .isSelected()
        .isEnabled()
        .isDeletable();
    spot<FilterChip>(children: [spotText('Spicy')])
        .withSelected(false)
        .withEnabled(false)
        .withDeletable(false)
        .existsOnce()
        .isNotSelected()
        .isDisabled()
        .isNotDeletable();
  });

  testWidgets('InputChip', (tester) async {
    await pumpChips(tester);

    // Enabled by onDeleted alone.
    spot<InputChip>(children: [spotText('Ada')])
        .withSelected(true)
        .withEnabled(true)
        .withDeletable(true)
        .existsOnce()
        .isSelected()
        .isEnabled()
        .isDeletable();
    spot<InputChip>(children: [spotText('Grace')])
        .withEnabled(true)
        .withDeletable(false)
        .existsOnce()
        .isNotSelected()
        .isEnabled()
        .isNotDeletable();
    // isEnabled: false wins over the callbacks.
    spot<InputChip>(children: [spotText('Linus')])
        .withEnabled(false)
        .withDeletable(false)
        .existsOnce()
        .isDisabled()
        .isNotDeletable();
    // No callback at all.
    spot<InputChip>(
      children: [spotText('Alan')],
    ).withEnabled(false).existsOnce().isDisabled();
    spot<InputChip>().withEnabled(true).existsExactlyNTimes(2);
  });

  testWidgets('names the selected state in the failure', (tester) async {
    await pumpChips(tester);

    expect(
      () {
        spot<FilterChip>(
          children: [spotText('Spicy')],
        ).existsOnce().isSelected();
      },
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: FilterChip with prop 'selected' that: "
              'is true, actual: <false>',
        ),
      ),
    );
  });
}

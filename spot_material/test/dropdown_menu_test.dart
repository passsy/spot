// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  const entries = [
    DropdownMenuEntry(value: 'apple', label: 'Apple'),
    DropdownMenuEntry(value: 'banana', label: 'Banana'),
  ];

  Future<void> pumpMenus(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Material(
          child: Column(
            children: [
              DropdownMenu<String>(
                label: Text('Fruit'),
                initialSelection: 'banana',
                dropdownMenuEntries: entries,
              ),
              DropdownMenu<String>(
                label: Text('Disabled'),
                enabled: false,
                dropdownMenuEntries: entries,
              ),
            ],
          ),
        ),
      ),
    );
  }

  final fruit = spot<DropdownMenu<String>>().withLabelText('Fruit');

  testWidgets('filters dropdown menus', (tester) async {
    await pumpMenus(tester);

    final menus = spot<DropdownMenu<String>>();
    menus.withText('Banana').existsOnce().hasLabelText('Fruit');
    menus.whereText((it) => it.isEmpty()).existsOnce().isDisabled();
    menus.withLabelText('Fruit').existsOnce();
    menus.whereLabelText((it) => it.startsWith('Dis')).existsOnce();
    menus.withInitialSelection('banana').existsOnce().hasText('Banana');
    menus.withInitialSelection('apple').doesNotExist();
    menus.withEnabled(true).existsOnce().hasLabelText('Fruit');
    menus.withEnabled(false).existsOnce().hasLabelText('Disabled');
  });

  testWidgets('asserts and reads dropdown menu props', (tester) async {
    await pumpMenus(tester);

    final menu = fruit.existsOnce();
    menu
        .hasText('Banana')
        .hasTextWhere((it) => it.startsWith('Ban'))
        .hasLabelText('Fruit')
        .hasLabelTextWhere((it) => it.equals('Fruit'))
        .hasInitialSelection('banana')
        .isEnabled();
    expect(menu.getText(), 'Banana');
    expect(menu.getLabelText(), 'Fruit');
    expect(menu.getInitialSelection(), 'banana');

    spot<DropdownMenu<String>>()
        .withEnabled(false)
        .existsOnce()
        .hasInitialSelection(null)
        .hasText('');
  });

  testWidgets('reads the label of the entry the user picked', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Material(
          child: DropdownMenu<String>(
            label: Text('Fruit'),
            initialSelection: 'banana',
            dropdownMenuEntries: entries,
          ),
        ),
      ),
    );

    await act.tap(fruit);
    // the first entries are an offstage copy that sizes the menu
    await act.tap(spot<MenuItemButton>().withChild(spotText('Apple')).last());
    fruit.existsOnce().hasText('Apple').hasInitialSelection('banana');
  });

  testWidgets('names the text in the failure', (tester) async {
    await pumpMenus(tester);

    expect(
      () => fruit.existsOnce().hasText('Apple'),
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: Element of DropdownMenu<String> with prop "
              "'text' that: equals 'Apple', actual: 'Banana'",
        ),
      ),
    );
  });
}

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> pumpItems(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Column(
            children: [
              MenuItemButton(
                onPressed: () {},
                shortcut: const SingleActivator(
                  LogicalKeyboardKey.keyS,
                  control: true,
                ),
                child: const Text('Save'),
              ),
              const MenuItemButton(child: Text('Paste')),
            ],
          ),
        ),
      ),
    );
  }

  void isCtrlS(Expectation<MenuSerializableShortcut> it) {
    it.isA<SingleActivator>()
      ..has((it) => it.trigger, 'trigger').equals(LogicalKeyboardKey.keyS)
      ..has((it) => it.control, 'control').isTrue();
  }

  testWidgets('filters menu items', (tester) async {
    await pumpItems(tester);

    final items = spot<MenuItemButton>();
    items.withEnabled(true).spotText('Save').existsOnce();
    items.withEnabled(false).spotText('Paste').existsOnce();
    items.whereShortcut(isCtrlS).existsOnce().isEnabled();
  });

  testWidgets('asserts and reads menu item props', (tester) async {
    await pumpItems(tester);

    final save = spot<MenuItemButton>().withEnabled(true).existsOnce();
    save.isEnabled().hasShortcutWhere(isCtrlS);
    expect(save.getShortcut(), isA<SingleActivator>());

    final paste = spot<MenuItemButton>().withEnabled(false).existsOnce();
    paste.isDisabled();
    expect(paste.getShortcut(), isNull);
  });

  testWidgets('names the state in the failure', (tester) async {
    await pumpItems(tester);

    expect(
      () => spot<MenuItemButton>().withEnabled(false).existsOnce().isEnabled(),
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: MenuItemButton with prop 'enabled' that: "
              'is true, actual: <false>',
        ),
      ),
    );
  });
}

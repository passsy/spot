// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> pumpDrawer(WidgetTester tester, {int? selectedIndex = 1}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NavigationDrawer(
            selectedIndex: selectedIndex,
            children: const [
              Text('Mail'),
              NavigationDrawerDestination(
                icon: Icon(Icons.home),
                label: Text('Home'),
              ),
              Divider(),
              NavigationDrawerDestination(
                icon: Icon(Icons.inbox),
                label: Text('Inbox'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('filters navigation drawers by selection', (tester) async {
    await pumpDrawer(tester);

    spot<NavigationDrawer>().withSelectedIndex(1).existsOnce();
    spot<NavigationDrawer>().withSelectedIndex(0).doesNotExist();
    spot<NavigationDrawer>().withSelectedLabel('Inbox').existsOnce();
    spot<NavigationDrawer>().withSelectedLabel('Home').doesNotExist();
    spot<NavigationDrawer>()
        .whereSelectedLabel((it) => it.startsWith('In'))
        .existsOnce();
  });

  testWidgets('counts only destinations, not headers', (tester) async {
    await pumpDrawer(tester);

    final drawer = spot<NavigationDrawer>().existsOnce();
    drawer
        .hasSelectedIndex(1)
        .hasSelectedLabel('Inbox')
        .hasSelectedLabelWhere((it) => it.endsWith('box'))
        .hasDestinationCount(2);
    expect(drawer.getSelectedIndex(), 1);
    expect(drawer.getSelectedLabel(), 'Inbox');
  });

  testWidgets('a drawer without selection has no label', (tester) async {
    await pumpDrawer(tester, selectedIndex: null);

    final drawer = spot<NavigationDrawer>().existsOnce();
    drawer.hasSelectedIndex(null).hasSelectedLabel(null);
    expect(drawer.getSelectedIndex(), isNull);
  });

  testWidgets('names the index in the failure', (tester) async {
    await pumpDrawer(tester);

    expect(
      () => spot<NavigationDrawer>().existsOnce().hasSelectedIndex(0),
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          'Failed to match widget: NavigationDrawer with prop '
              "'selectedIndex' that: equals <0>, actual: <1>",
        ),
      ),
    );
  });
}

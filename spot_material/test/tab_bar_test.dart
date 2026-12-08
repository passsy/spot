// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> pumpTabs(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: DefaultTabController(
          length: 3,
          child: Scaffold(
            body: TabBar(
              tabs: [
                Tab(text: 'Home'),
                Tab(text: 'Settings'),
                Tab(icon: Icon(Icons.info)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('filters tab bars by selection', (tester) async {
    await pumpTabs(tester);

    spot<TabBar>().withSelectedIndex(0).existsOnce();
    spot<TabBar>().withSelectedIndex(1).doesNotExist();
    spot<TabBar>().withSelectedLabel('Home').existsOnce();
    spot<TabBar>().withSelectedLabel('Settings').doesNotExist();
    spot<TabBar>().whereSelectedLabel((it) => it.startsWith('Ho')).existsOnce();
  });

  testWidgets('asserts and reads the selection', (tester) async {
    await pumpTabs(tester);

    final tabBar = spot<TabBar>().existsOnce();
    tabBar
        .hasSelectedIndex(0)
        .hasSelectedLabel('Home')
        .hasSelectedLabelWhere((it) => it.endsWith('me'))
        .hasTabCount(3);
    expect(tabBar.getSelectedIndex(), 0);
    expect(tabBar.getSelectedLabel(), 'Home');
  });

  testWidgets('follows the tab the user taps', (tester) async {
    await pumpTabs(tester);

    await act.tap(spotText('Settings'));
    await tester.pumpAndSettle();
    spot<TabBar>()
        .existsOnce()
        .hasSelectedIndex(1)
        .hasSelectedLabel('Settings');

    await act.tap(spot<Tab>().spotIcon(Icons.info));
    await tester.pumpAndSettle();
    spot<TabBar>().existsOnce().hasSelectedIndex(2).hasSelectedLabel(null);
  });

  testWidgets('reads the index of TabBar.controller', (tester) async {
    final controller = TabController(
      length: 2,
      initialIndex: 1,
      vsync: const TestVSync(),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TabBar(
            controller: controller,
            tabs: const [
              Tab(text: 'A'),
              Tab(text: 'B'),
            ],
          ),
        ),
      ),
    );

    spot<TabBar>().existsOnce().hasSelectedIndex(1).hasSelectedLabel('B');
  });

  testWidgets('names the index in the failure', (tester) async {
    await pumpTabs(tester);

    expect(
      () => spot<TabBar>().existsOnce().hasSelectedIndex(1),
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: Element of TabBar with prop "
              "'selectedIndex' that: equals <1>, actual: <0>",
        ),
      ),
    );
  });
}

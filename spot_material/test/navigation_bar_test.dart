// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> pumpBar(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: NavigationBar(
            selectedIndex: 1,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
              NavigationDestination(icon: Icon(Icons.inbox), label: 'Inbox'),
              NavigationDestination(icon: Icon(Icons.person), label: 'Me'),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('filters navigation bars by selection', (tester) async {
    await pumpBar(tester);

    spot<NavigationBar>().withSelectedIndex(1).existsOnce();
    spot<NavigationBar>().withSelectedIndex(0).doesNotExist();
    spot<NavigationBar>().withSelectedLabel('Inbox').existsOnce();
    spot<NavigationBar>().withSelectedLabel('Home').doesNotExist();
    spot<NavigationBar>()
        .whereSelectedLabel((it) => it.startsWith('In'))
        .existsOnce();
  });

  testWidgets('asserts and reads the selection', (tester) async {
    await pumpBar(tester);

    final bar = spot<NavigationBar>().existsOnce();
    bar
        .hasSelectedIndex(1)
        .hasSelectedLabel('Inbox')
        .hasSelectedLabelWhere((it) => it.endsWith('box'))
        .hasDestinationCount(3);
    expect(bar.getSelectedIndex(), 1);
    expect(bar.getSelectedLabel(), 'Inbox');
  });

  testWidgets('names the index in the failure', (tester) async {
    await pumpBar(tester);

    expect(
      () => spot<NavigationBar>().existsOnce().hasSelectedIndex(2),
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: NavigationBar with prop 'selectedIndex' "
              'that: equals <2>, actual: <1>',
        ),
      ),
    );
  });
}

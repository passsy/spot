// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> pumpRail(WidgetTester tester, {int? selectedIndex = 1}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NavigationRail(
            selectedIndex: selectedIndex,
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.home),
                label: Text('Home'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.inbox),
                label: Text('Inbox'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.person),
                label: Icon(Icons.person),
              ),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('filters navigation rails by selection', (tester) async {
    await pumpRail(tester);

    spot<NavigationRail>().withSelectedIndex(1).existsOnce();
    spot<NavigationRail>().withSelectedIndex(0).doesNotExist();
    spot<NavigationRail>().withSelectedLabel('Inbox').existsOnce();
    spot<NavigationRail>().withSelectedLabel('Home').doesNotExist();
    spot<NavigationRail>()
        .whereSelectedLabel((it) => it.startsWith('In'))
        .existsOnce();
  });

  testWidgets('asserts and reads the selection', (tester) async {
    await pumpRail(tester);

    final rail = spot<NavigationRail>().existsOnce();
    rail
        .hasSelectedIndex(1)
        .hasSelectedLabel('Inbox')
        .hasSelectedLabelWhere((it) => it.endsWith('box'))
        .hasDestinationCount(3);
    expect(rail.getSelectedIndex(), 1);
    expect(rail.getSelectedLabel(), 'Inbox');
  });

  testWidgets('a rail without selection has no label', (tester) async {
    await pumpRail(tester, selectedIndex: null);

    final rail = spot<NavigationRail>().existsOnce();
    rail.hasSelectedIndex(null).hasSelectedLabel(null);
    expect(rail.getSelectedIndex(), isNull);
  });

  testWidgets('a label that is not a Text reads as null', (tester) async {
    await pumpRail(tester, selectedIndex: 2);

    spot<NavigationRail>().existsOnce().hasSelectedLabel(null);
  });

  testWidgets('names the label in the failure', (tester) async {
    await pumpRail(tester);

    expect(
      () => spot<NavigationRail>().existsOnce().hasSelectedLabel('Home'),
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: NavigationRail with prop 'selectedLabel' "
              "that: equals 'Home', actual: 'Inbox'",
        ),
      ),
    );
  });
}

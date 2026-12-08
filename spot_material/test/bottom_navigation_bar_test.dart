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
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: 1,
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
              BottomNavigationBarItem(icon: Icon(Icons.inbox), label: 'Inbox'),
              BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Me'),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('filters bottom navigation bars by selection', (tester) async {
    await pumpBar(tester);

    spot<BottomNavigationBar>().withSelectedIndex(1).existsOnce();
    spot<BottomNavigationBar>().withSelectedIndex(0).doesNotExist();
    spot<BottomNavigationBar>().withSelectedLabel('Inbox').existsOnce();
    spot<BottomNavigationBar>().withSelectedLabel('Home').doesNotExist();
    spot<BottomNavigationBar>()
        .whereSelectedLabel((it) => it.startsWith('In'))
        .existsOnce();
  });

  testWidgets('asserts and reads the selection', (tester) async {
    await pumpBar(tester);

    final bar = spot<BottomNavigationBar>().existsOnce();
    bar
        .hasSelectedIndex(1)
        .hasSelectedLabel('Inbox')
        .hasSelectedLabelWhere((it) => it.endsWith('box'))
        .hasItemCount(3);
    expect(bar.getSelectedIndex(), 1);
    expect(bar.getSelectedLabel(), 'Inbox');
  });

  testWidgets('names the label in the failure', (tester) async {
    await pumpBar(tester);

    expect(
      () => spot<BottomNavigationBar>().existsOnce().hasSelectedLabel('Me'),
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          'Failed to match widget: BottomNavigationBar with prop '
              "'selectedLabel' that: equals 'Me', actual: 'Inbox'",
        ),
      ),
    );
  });
}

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
              ListTile(
                title: const Text('Inbox'),
                selected: true,
                dense: true,
                onTap: () {},
              ),
              ListTile(
                title: const Text('Archive'),
                subtitle: const Text('Old mail'),
                isThreeLine: true,
                onLongPress: () {},
              ),
              const ListTile(title: Text('Trash'), enabled: false),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('filters list tiles by state', (tester) async {
    await pumpTiles(tester);

    spot<ListTile>().withSelected(true).spotText('Inbox').existsOnce();
    spot<ListTile>().withSelected(false).existsExactlyNTimes(2);
    spot<ListTile>().withEnabled(false).spotText('Trash').existsOnce();
    spot<ListTile>().withEnabled(true).existsExactlyNTimes(2);
    spot<ListTile>().withDense(true).spotText('Inbox').existsOnce();
    spot<ListTile>().withDense(null).existsExactlyNTimes(2);
    spot<ListTile>().withIsThreeLine(true).spotText('Archive').existsOnce();
    spot<ListTile>().withTappable(true).existsExactlyNTimes(2);
    spot<ListTile>().withTappable(false).spotText('Trash').existsOnce();
  });

  testWidgets('asserts list tile state', (tester) async {
    await pumpTiles(tester);

    spot<ListTile>(children: [spotText('Inbox')])
        .existsOnce()
        .isEnabled()
        .isSelected()
        .hasDense(true)
        .hasIsThreeLine(null)
        .isTappable();
    spot<ListTile>(children: [spotText('Old mail')])
        .existsOnce()
        .isNotSelected()
        .hasDense(null)
        .hasIsThreeLine(true)
        .isTappable();
    spot<ListTile>(
      children: [spotText('Trash')],
    ).existsOnce().isDisabled().isNotTappable();
  });

  testWidgets('names the state in the failure', (tester) async {
    await pumpTiles(tester);

    expect(
      () {
        spot<ListTile>(children: [spotText('Trash')]).existsOnce().isSelected();
      },
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: ListTile with prop 'selected' that: "
              'equals <true>, actual: <false>',
        ),
      ),
    );
  });
}

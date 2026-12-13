// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  const sizes = [
    ButtonSegment(value: 's', label: Text('S')),
    ButtonSegment(value: 'm', label: Text('M')),
    ButtonSegment(value: 'l', label: Text('L')),
  ];

  Future<void> pumpButtons(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Column(
            children: [
              SegmentedButton<String>(
                segments: sizes,
                selected: const {'m', 's'},
                multiSelectionEnabled: true,
                onSelectionChanged: (_) {},
              ),
              SegmentedButton<String>(segments: sizes, selected: const {'l'}),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('filters segmented buttons by selected and enabled', (
    tester,
  ) async {
    await pumpButtons(tester);

    spot<SegmentedButton<String>>()
        .withSelected({'s', 'm'})
        .existsOnce()
        .isEnabled();
    spot<SegmentedButton<String>>()
        .whereSelected((it) => it.contains('l'))
        .existsOnce()
        .isDisabled();
    spot<SegmentedButton<String>>().withEnabled(true).existsOnce().hasSelected({
      'm',
      's',
    });
    spot<SegmentedButton<String>>().withEnabled(false).existsOnce().hasSelected(
      {'l'},
    );
    spot<SegmentedButton<String>>().withSelected({'m'}).doesNotExist();
  });

  testWidgets('asserts and reads the selection', (tester) async {
    await pumpButtons(tester);

    final multi = spot<SegmentedButton<String>>()
        .withEnabled(true)
        .existsOnce();
    multi
        .hasSelected({'s', 'm'})
        .hasSelectedWhere((it) => it.length.equals(2))
        .isEnabled();
    expect(multi.getSelected(), {'s', 'm'});

    final single = spot<SegmentedButton<String>>()
        .withEnabled(false)
        .existsOnce();
    single.isDisabled();
    expect(single.getSelected(), {'l'});
  });

  testWidgets('names the enabled state in the failure', (tester) async {
    await pumpButtons(tester);

    expect(
      () {
        spot<SegmentedButton<String>>()
            .withSelected({'l'})
            .existsOnce()
            .isEnabled();
      },
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: SegmentedButton<String> with prop "
              "'enabled' that: is true, actual: <false>",
        ),
      ),
    );
  });
}

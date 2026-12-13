// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  List<DropdownMenuItem<String>> items() {
    return const [
      DropdownMenuItem(value: 'apple', child: Text('Apple')),
      DropdownMenuItem(value: 'banana', child: Text('Banana')),
    ];
  }

  Future<void> pumpDropdowns(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Column(
            children: [
              DropdownButton<String>(
                value: 'banana',
                items: items(),
                onChanged: (_) {},
                hint: const Text('Pick a fruit'),
              ),
              DropdownButton<String>(
                items: items(),
                onChanged: null,
                hint: const Text('Pick a fruit'),
                disabledHint: const Text('No fruit today'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('filters dropdown buttons', (tester) async {
    await pumpDropdowns(tester);

    final dropdowns = spot<DropdownButton<String>>();
    dropdowns.withValue('banana').existsOnce().isEnabled();
    dropdowns.whereValue((it) => it.startsWith('ban')).existsOnce();
    dropdowns.withValue('apple').doesNotExist();
    dropdowns.withEnabled(true).existsOnce().hasValue('banana');
    dropdowns.withEnabled(false).existsOnce().hasValue(null);
    dropdowns.withHintText('Pick a fruit').existsOnce().isEnabled();
    dropdowns.withHintText('No fruit today').existsOnce().isDisabled();
    dropdowns.whereHintText((it) => it.contains('today')).existsOnce();
  });

  testWidgets('asserts and reads dropdown button props', (tester) async {
    await pumpDropdowns(tester);

    final enabled = spot<DropdownButton<String>>()
        .withEnabled(true)
        .existsOnce();
    enabled
        .hasValue('banana')
        .hasValueWhere((it) => it.endsWith('ana'))
        .isEnabled()
        .hasHintText('Pick a fruit')
        .hasHintTextWhere((it) => it.startsWith('Pick'));
    expect(enabled.getValue(), 'banana');
    expect(enabled.getHintText(), 'Pick a fruit');

    final disabled = spot<DropdownButton<String>>()
        .withEnabled(false)
        .existsOnce();
    disabled.isDisabled().hasHintText('No fruit today');
    expect(disabled.getValue(), isNull);
  });

  testWidgets('a dropdown button without items is disabled', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: DropdownButton<String>(items: const [], onChanged: (_) {}),
        ),
      ),
    );

    spot<DropdownButton<String>>().existsOnce().isDisabled().hasHintText(null);
  });

  testWidgets('finds the button of a DropdownButtonFormField', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: DropdownButtonFormField<String>(
            initialValue: 'apple',
            items: items(),
            onChanged: (_) {},
          ),
        ),
      ),
    );

    spot<DropdownButton<String>>().existsOnce().hasValue('apple').isEnabled();
  });

  testWidgets('selects the value the user picked', (tester) async {
    String? value;
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: StatefulBuilder(
            builder: (context, setState) {
              return DropdownButton<String>(
                value: value,
                items: items(),
                onChanged: (it) => setState(() => value = it),
              );
            },
          ),
        ),
      ),
    );

    await act.tap(spot<DropdownButton<String>>());
    await act.tap(spotText('Apple').last());
    spot<DropdownButton<String>>().existsOnce().hasValue('apple');
  });

  testWidgets('names the value in the failure', (tester) async {
    await pumpDropdowns(tester);

    expect(
      () => spot<DropdownButton<String>>()
          .withEnabled(true)
          .existsOnce()
          .hasValue('apple'),
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: DropdownButton<String> with prop 'value' "
              "that: equals 'apple', actual: 'banana'",
        ),
      ),
    );
  });
}

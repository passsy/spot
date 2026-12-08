// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> pumpTexts(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Material(
          child: Column(
            children: [
              SelectableText('Terms and conditions'),
              SelectableText('Fixed', enableInteractiveSelection: false),
            ],
          ),
        ),
      ),
    );
  }

  final terms = spot<SelectableText>().withSelectionEnabled(true);

  void select(int start, int end) {
    final editable = spot<EditableText>(parents: [terms]).existsOnce().widget;
    editable.controller.selection = TextSelection(
      baseOffset: start,
      extentOffset: end,
    );
  }

  testWidgets('filters selectable texts by selection', (tester) async {
    await pumpTexts(tester);

    terms.existsOnce();
    spot<SelectableText>()
        .withSelectionEnabled(false)
        .existsOnce()
        .isSelectionDisabled();
  });

  testWidgets('asserts and reads the selection', (tester) async {
    await pumpTexts(tester);

    final matcher = terms.existsOnce();
    matcher.isSelectionEnabled().hasSelectedText('');
    expect(matcher.getSelectedText(), '');

    select(0, 5);
    matcher
        .hasSelectedText('Terms')
        .hasSelectedTextWhere((it) => it.startsWith('Ter'));
    expect(matcher.getSelectedText(), 'Terms');
  });

  testWidgets('names the selection in the failure', (tester) async {
    await pumpTexts(tester);
    select(0, 5);

    expect(
      () => terms.existsOnce().hasSelectedText('Terms and'),
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: Element of SelectableText with prop "
              "'selectedText' that: equals 'Terms and', actual: 'Terms'",
        ),
      ),
    );
  });
}

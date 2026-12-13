// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> pumpDialog(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () {
                showDialog<void>(
                  context: context,
                  builder: (context) {
                    return AlertDialog(
                      title: const Text('Delete file?'),
                      content: const Text('This cannot be undone.'),
                      actions: [
                        TextButton(
                          onPressed: () {},
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () {},
                          child: const Text('Delete'),
                        ),
                      ],
                    );
                  },
                );
              },
              child: const Text('Open'),
            );
          },
        ),
      ),
    );
    await act.tap(spotText('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('filters alert dialogs by title and content', (tester) async {
    await pumpDialog(tester);

    spot<AlertDialog>().withTitleText('Delete file?').existsOnce();
    spot<AlertDialog>()
        .whereTitleText((it) => it.startsWith('Del'))
        .existsOnce();
    spot<AlertDialog>().withTitleText('Rename file?').doesNotExist();
    spot<AlertDialog>().withContentText('This cannot be undone.').existsOnce();
    spot<AlertDialog>()
        .whereContentText((it) => it.contains('undone'))
        .existsOnce();
    spot<AlertDialog>().spot<TextButton>().spotText('Cancel').existsOnce();
  });

  testWidgets('asserts and reads alert dialog props', (tester) async {
    await pumpDialog(tester);

    final dialog = spot<AlertDialog>().existsOnce();
    dialog
        .hasTitleText('Delete file?')
        .hasTitleTextWhere((it) => it.endsWith('?'))
        .hasContentText('This cannot be undone.')
        .hasContentTextWhere((it) => it.contains('cannot'));
    expect(dialog.getTitleText(), 'Delete file?');
    expect(dialog.getContentText(), 'This cannot be undone.');
  });

  testWidgets('reads a rich title and ignores other widgets', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AlertDialog(
          title: Text.rich(TextSpan(text: 'Rich')),
          content: Column(children: [Text('Line')]),
        ),
      ),
    );

    spot<AlertDialog>().existsOnce().hasTitleText('Rich').hasContentText(null);
    spot<AlertDialog>(children: [spotText('Line')]).existsOnce();
  });

  testWidgets('names the title in the failure', (tester) async {
    await pumpDialog(tester);

    expect(
      () {
        spot<AlertDialog>().existsOnce().hasTitleText('Rename file?');
      },
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: AlertDialog with prop 'titleText' that: "
              "equals 'Rename file?', actual: 'Delete file?'",
        ),
      ),
    );
  });
}

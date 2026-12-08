// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> showSnackBar(
    WidgetTester tester,
    SnackBar snackBar, {
    ThemeData? theme,
  }) async {
    final messenger = GlobalKey<ScaffoldMessengerState>();
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        scaffoldMessengerKey: messenger,
        home: const Scaffold(),
      ),
    );
    messenger.currentState!.showSnackBar(snackBar);
    await tester.pumpAndSettle();
  }

  final archived = SnackBar(
    content: const Text('Message archived'),
    action: SnackBarAction(label: 'Undo', onPressed: () {}),
    duration: const Duration(seconds: 10),
    showCloseIcon: true,
  );
  const offline = SnackBar(
    content: Row(children: [Icon(Icons.wifi_off), Text('Offline')]),
  );

  testWidgets('filters snack bars by content, action and icon', (tester) async {
    await showSnackBar(tester, archived);

    spot<SnackBar>().withContentText('Message archived').existsOnce();
    spot<SnackBar>()
        .whereContentText((it) => it.contains('archived'))
        .existsOnce();
    spot<SnackBar>().withContentText('Offline').doesNotExist();
    spot<SnackBar>().withActionLabel('Undo').existsOnce();
    spot<SnackBar>().whereActionLabel((it) => it.startsWith('Un')).existsOnce();
    spot<SnackBar>().withCloseIcon(true).existsOnce();
    spot<SnackBar>().withCloseIcon(false).doesNotExist();
  });

  testWidgets('reads a rich content and ignores other widgets', (tester) async {
    await showSnackBar(
      tester,
      const SnackBar(content: Text.rich(TextSpan(text: 'Rich message'))),
    );
    spot<SnackBar>().withContentText('Rich message').existsOnce();

    await showSnackBar(tester, offline);
    spot<SnackBar>().withContentText('Offline').doesNotExist();
    spot<SnackBar>(children: [spotText('Offline')]).existsOnce();
  });

  testWidgets('asserts and reads snack bar props', (tester) async {
    await showSnackBar(tester, archived);

    final snackBar = spot<SnackBar>().existsOnce();
    snackBar
        .hasContentText('Message archived')
        .hasContentTextWhere((it) => it.startsWith('Message'))
        .hasActionLabel('Undo')
        .hasActionLabelWhere((it) => it.isNotEmpty())
        .hasDuration(const Duration(seconds: 10))
        .hasDurationWhere((it) => it.isGreaterThan(const Duration(seconds: 4)))
        .hasCloseIcon();
    expect(snackBar.getContentText(), 'Message archived');
    expect(snackBar.getActionLabel(), 'Undo');
    expect(snackBar.getDuration(), const Duration(seconds: 10));
  });

  testWidgets('reads a snack bar without action', (tester) async {
    await showSnackBar(tester, offline);

    final snackBar = spot<SnackBar>().existsOnce();
    snackBar
        .hasContentText(null)
        .hasActionLabel(null)
        .hasDuration(const Duration(milliseconds: 4000))
        .hasNoCloseIcon();
    expect(snackBar.getContentText(), isNull);
    expect(snackBar.getActionLabel(), isNull);
  });

  testWidgets('reads the close icon from the theme', (tester) async {
    await showSnackBar(
      tester,
      offline,
      theme: ThemeData(
        snackBarTheme: const SnackBarThemeData(showCloseIcon: true),
      ),
    );

    spot<SnackBar>().existsOnce().hasCloseIcon();
  });

  testWidgets('names the action label in the failure', (tester) async {
    await showSnackBar(tester, archived);

    expect(
      () => spot<SnackBar>().existsOnce().hasActionLabel('Retry'),
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: SnackBar with prop 'actionLabel' that: "
              "equals 'Retry', actual: 'Undo'",
        ),
      ),
    );
  });
}

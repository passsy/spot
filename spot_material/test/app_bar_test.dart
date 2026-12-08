// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> pumpAppBars(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            AppBar(title: const Text('Inbox'), centerTitle: true),
            AppBar(
              title: const Text.rich(
                TextSpan(
                  text: 'Rich ',
                  children: [TextSpan(text: 'title')],
                ),
              ),
            ),
            AppBar(title: const Row(children: [Icon(Icons.star), Text('Row')])),
          ],
        ),
      ),
    );
  }

  testWidgets('filters app bars by title', (tester) async {
    await pumpAppBars(tester);

    spot<AppBar>().withTitleText('Inbox').existsOnce();
    spot<AppBar>().withTitleText('Rich title').existsOnce();
    spot<AppBar>().whereTitleText((it) => it.startsWith('Rich')).existsOnce();
    spot<AppBar>().withTitleText('Row').doesNotExist();
    spot<AppBar>(children: [spotText('Row')]).existsOnce();
    spot<AppBar>().withTitleCentered(true).existsOnce().hasTitleText('Inbox');
    spot<AppBar>().withTitleCentered(false).existsExactlyNTimes(2);
  });

  testWidgets('asserts and reads app bar props', (tester) async {
    await pumpAppBars(tester);

    final inbox = spot<AppBar>().withTitleText('Inbox').existsOnce();
    inbox
        .hasTitleText('Inbox')
        .hasTitleTextWhere((it) => it.endsWith('box'))
        .isTitleCentered();
    expect(inbox.getTitleText(), 'Inbox');

    final custom = spot<AppBar>(children: [spotText('Row')]).existsOnce();
    custom.hasTitleText(null).isTitleNotCentered();
    expect(custom.getTitleText(), isNull);
  });

  testWidgets('centers the title like Flutter does', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.iOS),
        home: Column(
          children: [
            AppBar(title: const Text('iOS')),
            AppBar(
              title: const Text('iOS actions'),
              actions: const [Icon(Icons.add), Icon(Icons.edit)],
            ),
            Theme(
              data: ThemeData(
                platform: TargetPlatform.iOS,
                appBarTheme: const AppBarTheme(centerTitle: false),
              ),
              child: AppBar(title: const Text('Themed')),
            ),
          ],
        ),
      ),
    );

    spot<AppBar>().withTitleText('iOS').existsOnce().isTitleCentered();
    spot<AppBar>()
        .withTitleText('iOS actions')
        .existsOnce()
        .isTitleNotCentered();
    spot<AppBar>().withTitleText('Themed').existsOnce().isTitleNotCentered();
  });

  testWidgets('names the title in the failure', (tester) async {
    await pumpAppBars(tester);

    expect(
      () {
        spot<AppBar>().withTitleText('Inbox').existsOnce().hasTitleText('Out');
      },
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: AppBar with prop 'titleText' that: "
              "equals 'Out', actual: 'Inbox'",
        ),
      ),
    );
  });
}

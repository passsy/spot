// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> pumpBadges(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Row(
            children: [
              Badge.count(count: 3, child: const Icon(Icons.mail)),
              Badge.count(count: 1200, child: const Icon(Icons.chat)),
              const Badge(
                label: Text('New'),
                isLabelVisible: false,
                child: Icon(Icons.star),
              ),
              const Badge(child: Icon(Icons.notifications)),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('filters badges by visibility and label', (tester) async {
    await pumpBadges(tester);

    spot<Badge>().withLabelText('3').existsOnce();
    spot<Badge>().withLabelText('999+').existsOnce();
    spot<Badge>().whereLabelText((it) => it.endsWith('+')).existsOnce();
    spot<Badge>().withLabelText('4').doesNotExist();
    spot<Badge>().withVisible(false).existsOnce().hasLabelText('New');
    spot<Badge>().withVisible(true).existsExactlyNTimes(3);
  });

  testWidgets('asserts and reads badge props', (tester) async {
    await pumpBadges(tester);

    final mail = spot<Badge>().withLabelText('3').existsOnce();
    mail
        .isVisible()
        .hasLabelText('3')
        .hasLabelTextWhere((it) => it.isNotEmpty());
    expect(mail.getLabelText(), '3');

    spot<Badge>().withLabelText('New').existsOnce().isHidden();

    final dot = spot<Badge>(children: [spotIcon(Icons.notifications)]);
    dot.existsOnce().isVisible().hasLabelText(null);
    expect(dot.existsOnce().getLabelText(), isNull);
  });

  testWidgets('names the label in the failure', (tester) async {
    await pumpBadges(tester);

    expect(
      () => spot<Badge>().withLabelText('3').existsOnce().hasLabelText('4'),
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: Badge with prop 'labelText' that: "
              "equals '4', actual: '3'",
        ),
      ),
    );
  });
}

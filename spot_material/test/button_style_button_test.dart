// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  const saveStyle = ButtonStyle(elevation: WidgetStatePropertyAll(4));

  Future<void> pumpButtons(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            ElevatedButton(
              onPressed: () {},
              style: saveStyle,
              child: const Text('Save'),
            ),
            const ElevatedButton(onPressed: null, child: Text('Disabled')),
            OutlinedButton(
              onPressed: null,
              onLongPress: () {},
              child: const Text('Hold'),
            ),
            const TextButton(onPressed: null, child: Text('Cancel')),
            FilledButton(onPressed: () {}, child: const Text('Send')),
          ],
        ),
      ),
    );
  }

  testWidgets('filters buttons by enabled state', (tester) async {
    await pumpButtons(tester);

    spot<ElevatedButton>()
        .withEnabled(true)
        .withChild(spotText('Save'))
        .existsOnce();
    spot<ElevatedButton>()
        .withEnabled(false)
        .withChild(spotText('Disabled'))
        .existsOnce();
    spot<OutlinedButton>().withEnabled(true).existsOnce();
    spot<TextButton>().withEnabled(true).doesNotExist();
    spot<TextButton>().withEnabled(false).existsOnce();
    spot<FilledButton>().withEnabled(true).existsOnce();
  });

  testWidgets('asserts and reads button props', (tester) async {
    await pumpButtons(tester);

    final save = spot<ElevatedButton>().withEnabled(true).existsOnce();
    save
        .isEnabled()
        .hasStyle(saveStyle)
        .hasStyleWhere(
          (it) => it.has((style) => style.elevation, 'elevation').isNotNull(),
        );
    expect(save.getStyle(), saveStyle);

    spot<ElevatedButton>().withEnabled(false).existsOnce().isDisabled();
    spot<OutlinedButton>().existsOnce().isEnabled().hasStyle(null);
    spot<TextButton>().existsOnce().isDisabled();
    final send = spot<FilledButton>().existsOnce().isEnabled();
    expect(send.getStyle(), isNull);
  });

  testWidgets('names the enabled state in the failure', (tester) async {
    await pumpButtons(tester);

    expect(
      () => spot<TextButton>().existsOnce().isEnabled(),
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: TextButton with prop 'enabled' that: "
              "is true, actual: <false>",
        ),
      ),
    );
  });
}

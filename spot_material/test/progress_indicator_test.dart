// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> pumpIndicators(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            CircularProgressIndicator(semanticsLabel: 'Loading'),
            CircularProgressIndicator(value: 0.25),
            LinearProgressIndicator(value: 0.75, semanticsLabel: 'Upload'),
          ],
        ),
      ),
    );
  }

  testWidgets('filters progress indicators by progress and label', (
    tester,
  ) async {
    await pumpIndicators(tester);

    spot<CircularProgressIndicator>().withValue(null).existsOnce();
    spot<CircularProgressIndicator>().withValue(0.25).existsOnce();
    spot<CircularProgressIndicator>()
        .whereValue((it) => it.isGreaterThan(0.1))
        .existsOnce()
        .hasValue(0.25);
    spot<CircularProgressIndicator>()
        .withDeterminate(false)
        .existsOnce()
        .hasSemanticsLabel('Loading');
    spot<CircularProgressIndicator>()
        .withSemanticsLabel('Loading')
        .existsOnce();
    spot<LinearProgressIndicator>()
        .withDeterminate(true)
        .withSemanticsLabel('Upload')
        .existsOnce();
    spot<LinearProgressIndicator>().withDeterminate(false).doesNotExist();
  });

  testWidgets('asserts and reads progress', (tester) async {
    await pumpIndicators(tester);

    final spinner = spot<CircularProgressIndicator>()
        .withSemanticsLabel('Loading')
        .existsOnce();
    spinner.hasValue(null).isIndeterminate().hasSemanticsLabel('Loading');
    expect(spinner.getValue(), isNull);

    final upload = spot<LinearProgressIndicator>().existsOnce();
    upload
        .hasValue(0.75)
        .hasValueWhere((it) => it.isLessThan(1))
        .isDeterminate()
        .hasSemanticsLabel('Upload');
    expect(upload.getValue(), 0.75);

    spot<CircularProgressIndicator>()
        .withValue(0.25)
        .existsOnce()
        .hasSemanticsLabel(null);
  });

  testWidgets('names the semantics label in the failure', (tester) async {
    await pumpIndicators(tester);

    expect(
      () {
        spot<LinearProgressIndicator>().existsOnce().hasSemanticsLabel(
          'Download',
        );
      },
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: LinearProgressIndicator with prop "
              "'semanticsLabel' that: equals 'Download', actual: 'Upload'",
        ),
      ),
    );
  });
}

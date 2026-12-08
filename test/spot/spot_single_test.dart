// ignore_for_file: avoid_unnecessary_containers, prefer_const_constructors, prefer_const_literals_to_create_immutables, deprecated_member_use_from_same_package

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';

import '../util/assert_error.dart';
import '../util/test_app.dart';

void main() {
  group('Catch early when spotSingle matches multiple widgets', () {
    testWidgets('case 1', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Container(
            child: Row(
              children: [
                Container(),
                Container(child: Text('Hello')),
              ],
            ),
          ),
        ),
      );

      expect(
        find.descendant(
          of: find.byType(Container),
          matching: find.byType(Text),
        ),
        findsOneWidget,
      );

      spotSingle<Text>(parents: [spot<Container>()]).existsOnce();

      expect(
        () => spotSingle<Text>(parents: [spotSingle<Container>()]).existsOnce(),
        throwsSpotErrorContaining([
          "Found 3 elements matching Container in widget tree, expected at most 1",
        ]),
      );
    });

    testWidgets('case 2', (tester) async {
      await tester.pumpWidget(
        TestApp(
          home: Column(
            children: [
              // two app bars
              Row(children: [Text('Test'), Text('Option')]),
              Row(children: [Text('Test')]),
            ],
          ),
        ),
      );

      final appBar = spotSingle<Row>();
      expect(
        () => appBar.spotSingle<Text>().existsOnce(),
        throwsSpotErrorContaining([
          "Found 2 elements matching Row in widget tree, expected at most 1",
        ]),
      );
    });
  });
}

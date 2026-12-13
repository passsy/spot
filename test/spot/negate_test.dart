// ignore_for_file: unnecessary_const, prefer_const_constructors, prefer_const_literals_to_create_immutables

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';

import '../util/assert_error.dart';
import '../util/test_app.dart';

void main() {
  testWidgets('doesNotExist() checks for non-existence', (tester) async {
    await tester.pumpWidget(TestApp(home: SizedBox()));
    spot<Placeholder>().doesNotExist();
  });

  testWidgets('negate child', (tester) async {
    await tester.pumpWidget(
      TestApp(
        home: Column(children: [Expanded(child: ListView())]),
      ),
    );
    spot<Column>().existsOnce();
    spot<Column>().withChild(spot<ListView>()).existsOnce();

    // check that Column does not have a child of type ListView
    spot<Column>().withChild(spot<ListView>().atMost(0)).doesNotExist();

    // check that Column does not have a child of type Placeholder
    spot<Column>().withChild(spot<Placeholder>().atMost(0)).existsOnce();
  });

  testWidgets('fail due to negate', (tester) async {
    await tester.pumpWidget(
      TestApp(
        home: Column(children: [Expanded(child: ListView())]),
      ),
    );

    expect(
      () => spot<Column>().withChild(spot<ListView>().atMost(0)).existsOnce(),
      throwsSpotErrorContaining([
        'Could not find Column with child ListView (amount: 0) in widget tree, expected exactly 1',
      ]),
    );
    expect(
      () => spot<Column>().withChild(spot<ListView>().atMost(0)).doesNotExist(),
      returnsNormally,
    );
  });

  testWidgets('negate parent - throws UnimplementedError', (tester) async {
    await tester.pumpWidget(
      TestApp(
        home: Column(children: [Expanded(child: ListView())]),
      ),
    );
    spot<Column>().existsOnce();
    spot<ListView>().withParent(spot<Column>()).existsOnce();

    // negates do not work yet
    expect(
      () =>
          spot<ListView>().withParent(spot<Column>().atMost(0)).doesNotExist(),
      throwsUnimplementedError,
    );
    expect(
      () => spot<ListView>()
          .withParent(spot<Placeholder>().atMost(0))
          .existsOnce(),
      throwsUnimplementedError,
    );
  });
}

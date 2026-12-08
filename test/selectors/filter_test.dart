// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';

import '../util/test_app.dart';

void main() {
  group('first', () {
    testWidgets('first sibling', (tester) async {
      await tester.pumpWidget(
        TestApp(home: Row(children: [Text('a'), Text('b'), Text('c')])),
      );
      spot<Text>().first().existsOnce().hasText('a');
    });

    testWidgets('first child', (tester) async {
      await tester.pumpWidget(
        TestApp(
          home: Center(
            child: Row(
              children: [
                Text('a'),
                Text('b'),
                Center(child: Text('c')),
              ],
            ),
          ),
        ),
      );
      // TODO find better way assert children
      final topMostCenter = spot<Center>().first();
      topMostCenter.spot<Row>().existsOnce();
    });

    testWidgets('first().copyWith() returns a single item', (tester) async {
      await tester.pumpWidget(
        TestApp(home: Row(children: [Text('a'), Text('b'), Text('c')])),
      );
      final first = spot<Text>().first();
      first.existsOnce().hasText('a');
      final copy = first.copyWith();
      copy.existsOnce().hasText('a');
    });
  });

  group('last', () {
    testWidgets('last sibling', (tester) async {
      await tester.pumpWidget(
        TestApp(home: Row(children: [Text('a'), Text('b'), Text('c')])),
      );
      spot<Text>().last().existsOnce().hasText('c');
    });

    testWidgets('last child', (tester) async {
      await tester.pumpWidget(
        TestApp(
          home: Center(
            child: Row(
              children: [
                Text('a'),
                Text('b'),
                Center(child: Text('c')),
              ],
            ),
          ),
        ),
      );
      final bottomCenter = spot<Center>().last();
      bottomCenter.spot<Text>().existsOnce().hasText('c');
    });
  });

  testWidgets('atIndex', (tester) async {
    await tester.pumpWidget(
      TestApp(home: Row(children: [Text('a'), Text('b'), Text('c')])),
    );

    spot<Text>().atIndex(1).withText('b').existsOnce();
    spot<Text>().atIndex(1).existsOnce().hasText('b');
  });

  testWidgets('atIndex does not throw any RangeError', (tester) async {
    await tester.pumpWidget(
      TestApp(home: Row(children: [Text('a'), Text('b'), Text('c')])),
    );

    // just report nothing found
    spot<Text>().atIndex(4).doesNotExist();
  });

  group('offstage', () {
    testWidgets('do not select offstage widgets by default', (tester) async {
      await tester.pumpWidget(
        TestApp(
          home: Row(
            children: [
              Text('a'),
              Text('b'),
              Offstage(child: Text('c')),
            ],
          ),
        ),
      );

      spot<Text>().existsAtMostNTimes(2);
      spotText('c').doesNotExist();
    });

    testWidgets('do not select onstage widgets when spot offstage', (
      tester,
    ) async {
      await tester.pumpWidget(
        TestApp(
          home: Row(
            children: [
              Text('a'),
              Text('b'),
              Offstage(child: Text('c')),
            ],
          ),
        ),
      );

      spot<Text>().existsAtMostNTimes(2);
      spotText('a').existsExactlyNTimes(1);
      spotText('c').doesNotExist();

      spotOffstage().spot<Text>().existsAtMostNTimes(1);
      spotOffstage().spotText('a').doesNotExist();
      spotOffstage().spotText('c').existsOnce();
    });

    testWidgets(
      'select offstage widgets when use .overrideWidgetPresence(VisibilityMode.offstage)',
      (tester) async {
        await tester.pumpWidget(
          TestApp(
            home: Row(
              children: [
                Text('a'),
                Text('b'),
                Offstage(child: Text('c')),
              ],
            ),
          ),
        );

        spotOffstage().spot<Text>().existsAtMostNTimes(3);
        spotOffstage().spotText('a').doesNotExist();
        spotOffstage().spotText('c').existsOnce();
        spotOffstage()
            .overrideWidgetPresence(WidgetPresence.onstage)
            .spotText('a')
            .existsOnce();
        spotOffstage()
            .overrideWidgetPresence(WidgetPresence.onstage)
            .spotText('c')
            .doesNotExist();

        spotText('a').existsOnce();
        spotText('c').doesNotExist();
        spotText(
          'a',
        ).overrideWidgetPresence(WidgetPresence.offstage).doesNotExist();
        spotText(
          'c',
        ).overrideWidgetPresence(WidgetPresence.offstage).existsOnce();

        spotOffstage().spotText('a').doesNotExist();
        spotOffstage().spotText('c').existsOnce();
        spotText('a')
            .overrideWidgetPresence(WidgetPresence.offstage)
            .overrideWidgetPresence(WidgetPresence.onstage)
            .existsOnce();
        spotText('c')
            .overrideWidgetPresence(WidgetPresence.offstage)
            .overrideWidgetPresence(WidgetPresence.onstage)
            .doesNotExist();
        spotText('a')
            .overrideWidgetPresence(WidgetPresence.offstage)
            .overrideWidgetPresence(WidgetPresence.onstage)
            .overrideWidgetPresence(WidgetPresence.offstage)
            .doesNotExist();
        spotText('c')
            .overrideWidgetPresence(WidgetPresence.offstage)
            .overrideWidgetPresence(WidgetPresence.onstage)
            .overrideWidgetPresence(WidgetPresence.offstage)
            .existsOnce();

        spot<Text>().withText('a').existsOnce();
        spot<Text>().withText('c').doesNotExist();
        spot<Text>()
            .withText('a')
            .overrideWidgetPresence(WidgetPresence.offstage)
            .doesNotExist();
        spot<Text>()
            .withText('c')
            .overrideWidgetPresence(WidgetPresence.offstage)
            .existsOnce();
      },
    );

    testWidgets(
      'select offstage widgets when use .overrideWidgetPresence(VisibilityMode.combined)',
      (tester) async {
        await tester.pumpWidget(
          TestApp(
            home: Row(
              children: [
                Text('a'),
                Text('b'),
                Offstage(child: Text('c')),
              ],
            ),
          ),
        );

        spotAllWidgets().spot<Text>().existsAtMostNTimes(3);
        spotAllWidgets().spotText('a').existsOnce();
        spotAllWidgets().spotText('c').existsOnce();
        spotAllWidgets()
            .overrideWidgetPresence(WidgetPresence.onstage)
            .spotText('a')
            .existsOnce();
        spotAllWidgets()
            .overrideWidgetPresence(WidgetPresence.onstage)
            .spotText('c')
            .doesNotExist();

        spotText('a').existsOnce();
        spotText('c').doesNotExist();
        spotText(
          'a',
        ).overrideWidgetPresence(WidgetPresence.combined).existsOnce();
        spotText(
          'c',
        ).overrideWidgetPresence(WidgetPresence.combined).existsOnce();

        spotAllWidgets().spotText('a').existsOnce();
        spotAllWidgets().spotText('c').existsOnce();
        spotText('a')
            .overrideWidgetPresence(WidgetPresence.offstage)
            .overrideWidgetPresence(WidgetPresence.combined)
            .existsOnce();
        spotText('c')
            .overrideWidgetPresence(WidgetPresence.offstage)
            .overrideWidgetPresence(WidgetPresence.combined)
            .existsOnce();
        spotText('a')
            .overrideWidgetPresence(WidgetPresence.onstage)
            .overrideWidgetPresence(WidgetPresence.combined)
            .existsOnce();
        spotText('c')
            .overrideWidgetPresence(WidgetPresence.onstage)
            .overrideWidgetPresence(WidgetPresence.combined)
            .existsOnce();

        spot<Text>().withText('a').existsOnce();
        spot<Text>().withText('c').doesNotExist();
        spot<Text>()
            .withText('a')
            .overrideWidgetPresence(WidgetPresence.combined)
            .existsOnce();
        spot<Text>()
            .withText('c')
            .overrideWidgetPresence(WidgetPresence.combined)
            .existsOnce();
      },
    );

    testWidgets('filter offstage in subtree of parent', (tester) async {
      await tester.pumpWidget(
        TestApp(
          home: Row(
            children: [
              Expanded(
                child: Offstage(
                  child: _Page(child: Column(children: [Text('a'), Text('b')])),
                ),
              ),
              Expanded(
                child: _Page(
                  child: Column(
                    children: [
                      Text('a'),
                      Offstage(child: Text('b')),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );

      spotText('a').existsExactlyNTimes(1);
      spotText('b').existsExactlyNTimes(0);

      spotOffstage().spotText('a').existsExactlyNTimes(1);
      spotOffstage().spotText('b').existsExactlyNTimes(2);

      // ignores offstage _Page
      spot<_Page>().spotText('a').existsExactlyNTimes(1);

      // only search the offstage scaffold
      spotOffstage().spotText('b').existsExactlyNTimes(2);

      spotOffstage().spot<_Page>().existsExactlyNTimes(1);
      spotOffstage().spotText('b').existsExactlyNTimes(2);
      spotOffstage().spot<_Page>().spotText('a').existsExactlyNTimes(1);

      // only search for widgets within the onstage _Page
      spot<_Page>().spotText('a').existsExactlyNTimes(1);

      // find offstage widgets within the onstage _Page only!
      spot<_Page>().spotOffstage().spotText('a').existsExactlyNTimes(0);
      spot<_Page>().spotOffstage().spotText('b').existsExactlyNTimes(1);
    });

    testWidgets('filter offstage in subtree of child', (tester) async {
      await tester.pumpWidget(
        TestApp(
          home: Row(
            children: [
              Expanded(
                child: _Page(child: Column(children: [Text('a'), Text('b')])),
              ),
              Expanded(
                child: _Page(
                  child: Column(
                    children: [
                      Text('a'),
                      Offstage(child: Text('b')),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );

      spot<Expanded>().existsExactlyNTimes(2);

      spot<Expanded>().withChild(spotText('a')).existsExactlyNTimes(2);
      spot<Expanded>().withChild(spotText('b')).existsOnce();

      // find onstage Expanded, with offstage Text b
      spot<Expanded>().withChild(spotOffstage().spotText('b')).existsOnce();
      spot<Expanded>().withChild(spotOffstage().spotText('a')).doesNotExist();
    });

    testWidgets('fullscreenDialog', (tester) async {
      await tester.pumpWidget(
        TestApp(
          home: Center(
            child: Builder(
              builder: (context) {
                return GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      PageRouteBuilder<void>(
                        pageBuilder: (context, animation, secondaryAnimation) {
                          return _Dialog(child: Text('dialog content'));
                        },
                      ),
                    );
                  },
                  child: Text('open dialog'),
                );
              },
            ),
          ),
        ),
      );

      spotText('open dialog').existsOnce();
      spotText('dialog content').doesNotExist();
      spotOffstage().spotText('dialog content').doesNotExist();

      await act.tap(spotText('open dialog'));
      await tester.pumpAndSettle();

      spot<_Dialog>().existsOnce();
      spotText('dialog content').existsOnce();

      spotText('open dialog').doesNotExist();
      spotOffstage().spotText('open dialog').existsOnce();
    });
  });
}

/// Stands in for a Scaffold: a page-like region to scope selectors to.
class _Page extends StatelessWidget {
  const _Page({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Stands in for an AlertDialog: the content of a pushed route.
class _Dialog extends StatelessWidget {
  const _Dialog({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(child: child);
}

// ignore_for_file: avoid_unnecessary_containers, prefer_const_constructors

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';

import '../util/test_app.dart';

void main() {
  testWidgets('parents can have parents too', (tester) async {
    await tester.pumpWidget(
      TestApp(
        home: Container(
          child: Column(
            children: [
              // app bar
              Row(
                children: [
                  DefaultTextStyle(
                    style: TextStyle(),
                    maxLines: 2,
                    child: Text('Pepe'),
                  ),
                  Wrap(
                    children: [
                      Container(
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),

                          /// find this button
                          child: GestureDetector(
                            onTap: () {},
                            child: const Icon(_home),
                          ),
                        ),
                      ),
                    ],
                  ),
                  GestureDetector(onTap: () {}, child: const Icon(_home)),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    final testApp = spot<TestApp>();
    final page = testApp.spot<Column>();
    final wrap = page.spot<Wrap>();

    // GestureDetector has parents with a different scope
    // and search is not limited to scope of GestureDetector
    page.spot<GestureDetector>(parents: [wrap]).existsOnce();
  });

  testWidgets('children can have parents too', (tester) async {
    await tester.pumpWidget(
      TestApp(
        home: Container(
          child: Column(
            children: [
              // app bar
              Row(
                children: [
                  DefaultTextStyle(
                    style: TextStyle(),
                    maxLines: 2,
                    child: Text('Pepe'),
                  ),
                  Wrap(
                    children: [
                      /// find this Container
                      Container(
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: GestureDetector(
                            onTap: () {},
                            child: const Icon(_home),
                          ),
                        ),
                      ),
                    ],
                  ),
                  GestureDetector(onTap: () {}, child: const Icon(_home)),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    final testApp = spot<TestApp>();
    final page = testApp.spot<Column>();
    final wrap = page.spot<Wrap>();

    final button = wrap.spot<GestureDetector>();

    page.spot<Container>(children: [button]).existsOnce();
  });

  testWidgets('children scope checks quantity only in subtree', (tester) async {
    await tester.pumpWidget(
      TestApp(
        home: Row(
          children: [
            Wrap(),
            Container(),
            Container(),
            Container(child: Wrap()),
          ],
        ),
      ),
    );
    final containers = spot<Container>();
    containers.existsExactlyNTimes(3);
    final wraps = spot<Wrap>();
    wraps.existsExactlyNTimes(2);

    // spot can be used matching only a single Wrap despite multiple Wraps being in the widget tree.
    // There is only a single Wrap in the subtree of the last Container, so this test passes.
    containers.withChild(spot<Wrap>()).existsOnce();

    // The child matcher can reach outside of the subtree. TestApp (parent) is defined outside.
    // Still both Wraps match, but only the one in the subtree is counted
    containers.withChild(spot<TestApp>().spot<Wrap>()).existsOnce();
  });

  testWidgets('children scope does not throw when quantity does not match', (
    tester,
  ) async {
    await tester.pumpWidget(
      TestApp(
        home: Row(
          children: [
            Wrap(),
            Container(),
            Container(),
            Container(child: Wrap(children: const [Wrap()])),
          ],
        ),
      ),
    );
    final containers = spot<Container>();
    containers.existsExactlyNTimes(3);
    final wraps = spot<Wrap>();
    wraps.existsExactlyNTimes(3);

    // child query expects one or more Wraps, which can be found
    containers.withChild(spot<Wrap>()).existsOnce();
    // exactly two child Wraps can be found
    containers.withChild(spot<Wrap>().amount(2)).existsOnce();
    // Enforcing a single Wrap fails because the subtree of Container has two Wraps
    containers.withChild(spot<Wrap>().amount(1)).doesNotExist();
    containers.withChild(spot<Wrap>().atLeast(1)).existsOnce();
    containers.withChild(spot<Wrap>().atMost(1)).doesNotExist();
    // It does not throw though! The child constraints are filter and do not enforce that every Container must have a single Wrap
  });

  testWidgets('quantity matching amount throws during snapshot', (
    tester,
  ) async {
    await tester.pumpWidget(
      TestApp(
        home: Row(
          children: [
            Wrap(),
            Container(),
            Container(),
            Container(child: Wrap(children: const [Wrap()])),
          ],
        ),
      ),
    );

    spot<Placeholder>().doesNotExist();
    spot<Placeholder>().atMost(1).doesNotExist();
    spot<Placeholder>().atLeast(1).doesNotExist();
    spot<Placeholder>().amount(1).doesNotExist();

    final containers = spot<Container>();
    containers.existsExactlyNTimes(3);
    final wraps = spot<Wrap>();
    wraps.existsExactlyNTimes(3);

    // just taking a snapshot doesn't throw
    spot<Wrap>().amount(2).snapshot();
    spot<Wrap>().amount(3).snapshot();
    spot<Wrap>().amount(4).snapshot();
    // TODO create a method that actually does validate the amount. evaluate()?

    // Check for no matches when amount does not match
    spot<Wrap>().amount(2).existsExactlyNTimes(3);
    spot<Wrap>().amount(3).existsExactlyNTimes(3);
    spot<Wrap>().amount(4).existsExactlyNTimes(3);
  });

  testWidgets('withChild', (tester) async {
    await tester.pumpWidget(
      TestApp(
        home: Row(
          children: [
            Container(),
            Container(),
            Container(child: Wrap()),
          ],
        ),
      ),
    );
    final containers = spot<Container>();
    containers.existsExactlyNTimes(3);
    containers.withChild(spot<Wrap>()).existsOnce();
    containers.withChildren([spot<Wrap>()]).existsOnce();
  });

  testWidgets('withChild(a).withChild(b) == withChildren(a,b)', (tester) async {
    await tester.pumpWidget(
      TestApp(
        home: Row(
          children: [
            Container(),
            Container(),
            Container(child: Wrap(children: const [Center()])),
          ],
        ),
      ),
    );
    final withChildTwice =
        spot<Container>().withChild(spot<Center>()).withChild(spot<Wrap>())
          ..existsOnce();
    final withChildren = spot<Container>().withChildren([
      spot<Center>(),
      spot<Wrap>(),
    ])..existsOnce();

    expect(withChildTwice.children.length, 2);
    expect(withChildren.children.length, 2);
  });

  testWidgets('withParent', (tester) async {
    await tester.pumpWidget(
      TestApp(
        home: Row(
          children: [
            Container(),
            Container(),
            Wrap(children: [Container()]),
          ],
        ),
      ),
    );
    final containers = spot<Container>();
    containers.existsExactlyNTimes(3);
    containers.withParent(spot<Wrap>()).existsOnce();
    containers.withParents([spot<Wrap>()]).existsOnce();
  });

  testWidgets('withParent(a).withParent(b) == withParents(a,b)', (
    tester,
  ) async {
    await tester.pumpWidget(
      TestApp(
        home: Row(
          children: [
            Text('Test'),
            Wrap(children: [Center(child: Container())]),
          ],
        ),
      ),
    );
    final withParentTwice =
        spot<Container>().withParent(spot<Center>()).withParent(spot<Wrap>())
          ..existsOnce();
    final withParents = spot<Container>().withParents([
      spot<Center>(),
      spot<Wrap>(),
    ])..existsOnce();

    expect(withParentTwice.parents.length, 2);
    expect(withParents.parents.length, 2);
  });
}

const _home = IconData(0xe318, fontFamily: 'MaterialIcons');

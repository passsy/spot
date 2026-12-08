// ignore_for_file: avoid_unnecessary_containers, prefer_const_constructors

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';

import 'util/test_app.dart';

void main() {
  testWidgets('narrow down search down the tree', (tester) async {
    timeline.mode = TimelineMode.always;
    await loadAppFonts();
    await tester.pumpWidget(
      TestApp(
        home: Container(
          child: Column(
            children: [
              // app bar
              Row(
                children: [
                  DefaultTextStyle.merge(maxLines: 2, child: Text('Pepe')),
                  Wrap(
                    children: [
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

    spot<Text>().first().existsOnce().hasText('Pepe');

    final WidgetSelector<Column> page = spot<TestApp>().spot<Column>();
    final appBar = page.spot<Row>();

    final container = page.spot<Container>()..existsOnce();

    appBar
        .spotIcon(_home, parents: [spot<GestureDetector>(), container])
        .existsOnce();

    appBar
        .spot<GestureDetector>(children: [spotIcon(_settings)])
        .doesNotExist();

    timeline.addEvent(details: 'myEvent', eventType: 'myEvent');

    appBar
        .spotIcon(_settings, parents: [spot<GestureDetector>()])
        .doesNotExist();

    appBar
        .spotIcon(_home, parents: [spot<GestureDetector>()])
        .existsExactlyNTimes(2);

    // finder alternative
    // expect(find.byIcon(_settings), findsOneWidget);
  });
}

const _home = IconData(0xe318, fontFamily: 'MaterialIcons');
const _settings = IconData(0xe57f, fontFamily: 'MaterialIcons');

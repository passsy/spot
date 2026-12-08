// ignore_for_file: prefer_const_constructors

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';

void main() {
  testWidgets('Add event', (_) async {
    final id = timeline.addEvent(
      details: 'details',
      eventType: 'type 1',
      color: Colors.indigo,
    );
    final latestEvent = timeline.events.last;
    expect(latestEvent.details, 'details');
    expect(latestEvent.eventType.label, 'type 1');
    expect(latestEvent.eventType.color, Colors.indigo);
    expect(latestEvent.id, id);
  });

  testWidgets('Remove event', (_) async {
    final id = timeline.addEvent(details: 'details', eventType: 'type 1');
    expect(timeline.events, hasLength(1));

    timeline.removeEvent(id);
    expect(timeline.events, isEmpty);
  });

  testWidgets('Remove unknown event', (_) async {
    expect(
      () => timeline.removeEvent(const TimelineEventId('a')),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains("Event with id 'a' not found"),
        ),
      ),
    );
  });

  testWidgets('Update event', (_) async {
    final id = timeline.addEvent(
      details: 'a',
      eventType: 'type 1',
      color: Colors.yellow,
    );
    final a = timeline.events.first;
    expect(a.id, id);
    expect(a.details, 'a');
    expect(a.eventType.label, 'type 1');
    expect(a.eventType.color, Colors.yellow);

    timeline.updateEvent(
      id: id,
      details: 'b',
      eventType: 'type 2',
      description: 'asc',
      color: Colors.red,
    );
    final b = timeline.events.first;
    expect(b.id, id);
    expect(b.details, 'b');
    expect(b.eventType.label, 'type 2');
    expect(b.eventType.color, Colors.red);
    expect(timeline.events, hasLength(1));
  });

  testWidgets('Update unknown event', (_) async {
    expect(
      () => timeline.updateEvent(id: const TimelineEventId('a')),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains("Event with id 'a' not found"),
        ),
      ),
    );
  });

  testWidgets('events share a frame number until another frame is pumped', (
    tester,
  ) async {
    timeline.addEvent(details: 'first', eventType: 'Assertion');
    timeline.addEvent(details: 'second', eventType: 'Assertion');

    expect(timeline.events.map((event) => event.frameNumber), [1, 1]);

    await tester.pumpWidget(const SizedBox());
    timeline.addEvent(details: 'third', eventType: 'Assertion');

    expect(timeline.events.map((event) => event.frameNumber), [1, 1, 2]);
  });

  test('TimelineEventId.toString()', () {
    expect(TimelineEventId('a').toString(), 'a');
  });
  testWidgets('an event read after later frames shows its own frame', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(child: SizedBox(width: 120, child: Text('first frame'))),
      ),
    );
    timeline.addEvent(
      details: 'first',
      eventType: 'type',
      screenshot: timeline.takeScreenshotSync(),
    );

    // The trees are only built once read, long after the first frame is gone.
    await tester.pumpWidget(
      MaterialApp(home: Center(child: Text('second frame'))),
    );
    final event = timeline.events.single;

    expect(event.widgetTree, contains('first frame'));
    expect(event.widgetTree, isNot(contains('second frame')));
    final root = event.structuredWidgetTree['root'] as Map<String, dynamic>;
    final sizedBox = _findStructuredNode(root, 'SizedBox')!;
    final bounds = sizedBox['bounds'] as Map<String, dynamic>;
    // Bounds are in the pixels of the screenshot.
    expect(bounds['width'], 120 * tester.view.devicePixelRatio);
    expect(sizedBox['isUserCode'], isTrue);
  });

  test('TimelineEventId.equals', () {
    expect(TimelineEventId('a'), TimelineEventId('a'));
    expect(TimelineEventId('a'), isNot(TimelineEventId('b')));
  });
}

Map<String, dynamic>? _findStructuredNode(
  Map<String, dynamic> node,
  String name,
) {
  if (node['name'] == name) {
    return node;
  }
  for (final child in node['children'] as List<dynamic>) {
    final match = _findStructuredNode(child as Map<String, dynamic>, name);
    if (match != null) {
      return match;
    }
  }
  return null;
}

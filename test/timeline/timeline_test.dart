// ignore_for_file: prefer_const_constructors

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';

import '../util/test_app.dart';
import '../util/wasm_skips.dart';

const _indigo = Color(0xFF3F51B5);
const _yellow = Color(0xFFFFEB3B);
const _red = Color(0xFFF44336);

void main() {
  testWidgets('Add event', (_) async {
    final id = timeline.addEvent(
      details: 'details',
      eventType: 'type 1',
      color: _indigo,
    );
    final latestEvent = timeline.events.last;
    expect(latestEvent.details, 'details');
    expect(latestEvent.eventType.label, 'type 1');
    expect(latestEvent.eventType.color, _indigo);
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
      color: _yellow,
    );
    final a = timeline.events.first;
    expect(a.id, id);
    expect(a.details, 'a');
    expect(a.eventType.label, 'type 1');
    expect(a.eventType.color, _yellow);

    timeline.updateEvent(
      id: id,
      details: 'b',
      eventType: 'type 2',
      description: 'asc',
      color: _red,
    );
    final b = timeline.events.first;
    expect(b.id, id);
    expect(b.details, 'b');
    expect(b.eventType.label, 'type 2');
    expect(b.eventType.color, _red);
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

  testWidgets('an event read after later frames shows its own frame', (
    tester,
  ) async {
    Widget app({required double width, required String text}) {
      return TestApp(
        home: Center(
          child: SizedBox(width: width, child: Text(text)),
        ),
      );
    }

    await tester.pumpWidget(app(width: 120, text: 'first frame'));
    timeline.addEvent(
      details: 'first',
      eventType: 'type',
      screenshot: timeline.takeScreenshotSync(),
    );

    // The trees are only built once read, long after the first frame is gone.
    // By then the same render objects are laid out for the second frame.
    await tester.pumpWidget(app(width: 300, text: 'second frame'));
    final event = timeline.events.single;

    expect(event.widgetTree, contains('first frame'));
    expect(event.widgetTree, isNot(contains('second frame')));
    final root = event.structuredWidgetTree['root'] as Map<String, dynamic>;
    final sizedBox = _findStructuredNode(root, 'SizedBox')!;
    final bounds = sizedBox['bounds'] as Map<String, dynamic>;
    // Bounds are in the pixels of the screenshot.
    expect(bounds['width'], 120 * tester.view.devicePixelRatio);
    if (!noWidgetLocationsOnWasm) {
      expect(sizedBox['isUserCode'], isTrue);
    }
    final renderProperties = (sizedBox['renderProperties'] as List)
        .cast<Map<String, String>>();
    final size = renderProperties.firstWhere((it) => it['name'] == 'size');
    expect(size['value'], startsWith('Size(120.0, '));
    final constraints = renderProperties.firstWhere(
      (it) => it['name'] == 'constraints',
    );
    expect(constraints['value'], contains('BoxConstraints'));
    expect(renderProperties.where((it) => it['name'] == 'creator'), isNotEmpty);
  });

  testWidgets(
    'an event without a full-screen capture still copies its render objects',
    (tester) async {
      await tester.pumpWidget(
        TestApp(
          home: Center(
            child: RepaintBoundary(
              child: SizedBox(width: 120, child: Text('boxed')),
            ),
          ),
        ),
      );
      timeline.addEvent(details: 'no capture', eventType: 'type');
      // Captures only the RepaintBoundary, so the single walk from the root
      // does not apply and the render objects are copied on their own.
      timeline.addEvent(
        details: 'element capture',
        eventType: 'type',
        screenshot: timeline.takeScreenshotSync(selector: spot<SizedBox>()),
      );
      await tester.pumpWidget(const SizedBox());

      for (final event in timeline.events) {
        final root = event.structuredWidgetTree['root'] as Map<String, dynamic>;
        final sizedBox = _findStructuredNode(root, 'SizedBox')!;
        final renderProperties = (sizedBox['renderProperties'] as List)
            .cast<Map<String, String>>();
        final size = renderProperties.firstWhere((it) => it['name'] == 'size');
        expect(
          size['value'],
          startsWith('Size(120.0, '),
          reason: event.details,
        );
      }
      final captured = _findStructuredNode(
        timeline.events.last.structuredWidgetTree['root']
            as Map<String, dynamic>,
        'SizedBox',
      )!;
      expect(captured['bounds'], isNotNull);
    },
  );

  testWidgets('full diagnostics replace a lightweight copy already read', (
    tester,
  ) async {
    await tester.pumpWidget(
      TestApp(
        home: Center(child: SizedBox(width: 120, child: Text('frame'))),
      ),
    );
    timeline.addEvent(
      details: 'lightweight',
      eventType: 'type',
      screenshot: timeline.takeScreenshotSync(),
    );
    List<String?> renderPropertyNames() {
      final root =
          timeline.events.first.structuredWidgetTree['root']
              as Map<String, dynamic>;
      final sizedBox = _findStructuredNode(root, 'SizedBox')!;
      return (sizedBox['renderProperties'] as List)
          .cast<Map<String, String>>()
          .map((it) => it['name'])
          .toList();
    }

    // Reading it caches the structured tree of the lightweight copy.
    expect(renderPropertyNames(), isNot(contains('additionalConstraints')));

    // Same frame, now recorded in full.
    timeline.mode = TimelineMode.always;
    addTearDown(() => timeline.mode = TimelineMode.off);
    timeline.addEvent(details: 'full', eventType: 'type');

    expect(renderPropertyNames(), contains('additionalConstraints'));
  });

  testWidgets('TimelineMode.always records full render-object diagnostics', (
    tester,
  ) async {
    timeline.mode = TimelineMode.always;
    addTearDown(() => timeline.mode = TimelineMode.off);
    await tester.pumpWidget(
      TestApp(
        home: Center(child: SizedBox(width: 120, child: Text('frame'))),
      ),
    );
    timeline.addEvent(
      details: 'first',
      eventType: 'type',
      screenshot: timeline.takeScreenshotSync(),
    );
    await tester.pumpWidget(const SizedBox());

    final root =
        timeline.events.single.structuredWidgetTree['root']
            as Map<String, dynamic>;
    final sizedBox = _findStructuredNode(root, 'SizedBox')!;
    final renderProperties = (sizedBox['renderProperties'] as List)
        .cast<Map<String, String>>();
    final additionalConstraints = renderProperties.firstWhere(
      (it) => it['name'] == 'additionalConstraints',
    );
    expect(
      additionalConstraints['value'],
      'BoxConstraints(w=120.0, 0.0<=h<=Infinity)',
    );
  });

  group('capture in full', () {
    Future<TextEditingController> pumpTextField(WidgetTester tester) async {
      final controller = TextEditingController(text: 'first');
      addTearDown(controller.dispose);
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      await tester.pumpWidget(
        TestApp(
          home: EditableText(
            controller: controller,
            focusNode: focusNode,
            style: const TextStyle(fontSize: 14, color: _indigo),
            cursorColor: _indigo,
            backgroundCursorColor: _yellow,
          ),
        ),
      );
      return controller;
    }

    String editableTextOf(TimelineEvent event) {
      return event.widgetTree
          .split('\n')
          .firstWhere((line) => line.trim().startsWith('EditableText'));
    }

    testWidgets('captureNextFrameInFull shows the controller of that frame', (
      tester,
    ) async {
      final controller = await pumpTextField(tester);
      timeline.captureNextFrameInFull();
      timeline.addEvent(details: 'first', eventType: 'type');

      controller.text = 'second';
      await tester.pump();
      timeline.addEvent(details: 'second', eventType: 'type');

      controller.text = 'third';
      await tester.pump();

      final [first, second] = timeline.events;
      expect(editableTextOf(first), contains('┤first├'));
      final root = first.structuredWidgetTree['root'] as Map<String, dynamic>;
      final editableText = _findStructuredNode(root, 'EditableText')!;
      final properties = (editableText['widgetProperties'] as List)
          .cast<Map<String, String>>();
      final controllerProperty = properties.firstWhere(
        (it) => it['name'] == 'controller',
      );
      expect(controllerProperty['value'], contains('┤first├'));
      // Only the next frame. The second one is described late, with the text
      // the controller holds by then.
      expect(editableTextOf(second), contains('┤third├'));
      // The report shows its hint for frames that were not captured in full.
      expect(first.structuredWidgetTree['capturedInFull'], isTrue);
      expect(second.structuredWidgetTree['capturedInFull'], isFalse);
    });

    testWidgets('captureRemainingFramesInFull shows every frame as it was', (
      tester,
    ) async {
      final controller = await pumpTextField(tester);
      timeline.captureRemainingFramesInFull();
      timeline.addEvent(details: 'first', eventType: 'type');

      controller.text = 'second';
      await tester.pump();
      timeline.addEvent(details: 'second', eventType: 'type');

      controller.text = 'third';
      await tester.pump();

      expect(timeline.events.map(editableTextOf), [
        contains('┤first├'),
        contains('┤second├'),
      ]);
    });

    testWidgets('every capture of a frame in full keeps its values', (
      tester,
    ) async {
      final controller = await pumpTextField(tester);
      timeline.captureNextFrameInFull();
      timeline.addEvent(
        details: 'captured',
        eventType: 'type',
        screenshot: timeline.takeScreenshotSync(),
      );
      timeline.addEvent(details: 'not captured', eventType: 'type');

      controller.text = 'second';
      await tester.pump();

      final captured = timeline.events.first.structuredWidgetTree;
      final root = captured['root'] as Map<String, dynamic>;
      final editableText = _findStructuredNode(root, 'EditableText')!;
      final properties = (editableText['widgetProperties'] as List)
          .cast<Map<String, String>>();
      final controllerProperty = properties.firstWhere(
        (it) => it['name'] == 'controller',
      );
      expect(controllerProperty['value'], contains('┤first├'));
      expect(captured['capturedInFull'], isTrue);
    });

    testWidgets('earlier captures of the frame are captured in full too', (
      tester,
    ) async {
      final controller = await pumpTextField(tester);
      // The report shows the first screenshot of a frame.
      timeline.addEvent(
        details: 'before',
        eventType: 'type',
        screenshot: timeline.takeScreenshotSync(),
      );
      timeline.captureNextFrameInFull();
      timeline.addEvent(details: 'captured', eventType: 'type');

      controller.text = 'second';
      await tester.pump();

      final [before, captured] = timeline.events;
      expect(before.structuredWidgetTree['capturedInFull'], isTrue);
      expect(captured.structuredWidgetTree['capturedInFull'], isTrue);
    });
  });

  testWidgets('a new screenshot of an updated event is measured as well', (
    tester,
  ) async {
    await tester.pumpWidget(
      TestApp(
        home: Center(child: SizedBox(width: 120, child: Text('frame'))),
      ),
    );
    final id = timeline.addEvent(details: 'no capture', eventType: 'type');
    expect(timeline.events.single.structuredWidgetTree['captureWidth'], isNull);

    timeline.updateEvent(id: id, screenshot: timeline.takeScreenshotSync());
    await tester.pumpWidget(const SizedBox());

    final tree = timeline.events.single.structuredWidgetTree;
    expect(tree['captureWidth'], isNotNull);
    final sizedBox = _findStructuredNode(
      tree['root'] as Map<String, dynamic>,
      'SizedBox',
    )!;
    final bounds = sizedBox['bounds'] as Map<String, dynamic>;
    expect(bounds['width'], 120 * tester.view.devicePixelRatio);
  });

  test('TimelineEventId.toString()', () {
    expect(TimelineEventId('a').toString(), 'a');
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

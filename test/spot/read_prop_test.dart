// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';

void main() {
  group('WidgetSelector', () {
    testWidgets('getWidgetProp', (tester) async {
      await tester.pumpWidget(const _MyContainer(color: Colors.white54));
      final color = spot<_MyContainer>().getWidgetProp(
        widgetProp('color', (widget) => widget.color),
      );
      expect(color, Colors.white54);
    });

    testWidgets('getWidgetProp AnyText', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: Text('hello'))),
      );
      final text = spotText(
        'hello',
      ).getWidgetProp(widgetProp('data', (widget) => widget.text));
      expect(text, 'hello');
    });

    testWidgets('getElementProp', (tester) async {
      await tester.pumpWidget(const _MyContainer(color: Colors.white54));
      final innerValue = spot<_MyContainer>().getElementProp(
        elementProp('innerValue', (el) {
          return ((el as StatefulElement).state as _MyContainerState)
              .innerValue;
        }),
      );
      expect(innerValue, 'stateValue');
    });

    testWidgets('getStateProp', (tester) async {
      await tester.pumpWidget(const _MyContainer(color: Colors.white54));
      final innerValue = spot<_MyContainer>().getStateProp(
        stateProp<_MyContainerState, String>('innerValue', (s) => s.innerValue),
      );
      expect(innerValue, 'stateValue');

      // alternate syntax
      spot<_MyContainer>().getStateProp(
        stateProp('innerValue', (_MyContainerState s) => s.innerValue),
      );
    });

    testWidgets('getRenderObjectProp', (tester) async {
      await tester.pumpWidget(const _MyContainer(color: Colors.white54));
      final size = spot<_MyContainer>().getRenderObjectProp(
        renderObjectProp<RenderBox, Size>('size', (r) => r.size),
      );
      expect(size, const Size(800.0, 600.0));
    });

    testWidgets('getDiagnosticProp', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Tooltip(message: 'Open navigation menu', child: SizedBox()),
        ),
      );
      final message = spot<Tooltip>().getDiagnosticProp<String>('message');
      expect(message, 'Open navigation menu');
    });
  });

  group('WidgetMatcher', () {
    testWidgets('getWidgetProp', (tester) async {
      await tester.pumpWidget(const _MyContainer(color: Colors.white54));
      final color = spot<_MyContainer>().existsOnce().getWidgetProp(
        widgetProp('color', (widget) => widget.color),
      );
      expect(color, Colors.white54);
    });

    testWidgets('getWidgetProp AnyText', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: Text('hello'))),
      );
      final text = spotText(
        'hello',
      ).existsOnce().getWidgetProp(widgetProp('data', (widget) => widget.text));
      expect(text, 'hello');
    });

    testWidgets('getElementProp', (tester) async {
      await tester.pumpWidget(const _MyContainer(color: Colors.white54));
      final innerValue = spot<_MyContainer>().existsOnce().getElementProp(
        elementProp('innerValue', (el) {
          return ((el as StatefulElement).state as _MyContainerState)
              .innerValue;
        }),
      );
      expect(innerValue, 'stateValue');
    });

    testWidgets('getStateProp', (tester) async {
      await tester.pumpWidget(const _MyContainer(color: Colors.white54));
      final innerValue = spot<_MyContainer>().existsOnce().getStateProp(
        stateProp<_MyContainerState, String>('innerValue', (s) => s.innerValue),
      );

      expect(innerValue, 'stateValue');

      // alternate syntax
      spot<_MyContainer>().existsOnce().getStateProp(
        stateProp('innerValue', (_MyContainerState s) => s.innerValue),
      );
    });

    testWidgets('getRenderObjectProp', (tester) async {
      await tester.pumpWidget(const _MyContainer(color: Colors.white54));
      final size = spot<_MyContainer>().existsOnce().getRenderObjectProp(
        renderObjectProp<RenderBox, Size>('size', (r) => r.size),
      );
      expect(size, const Size(800.0, 600.0));
    });
  });
  group('layers', () {
    final innerValue = stateProp(
      'innerValue',
      (_MyContainerState s) => s.innerValue,
    );
    final nullableValue = stateProp(
      'nullableValue',
      (_MyContainerState s) => s.nullableValue,
    );
    final size = renderObjectProp('size', (RenderBox box) => box.size);
    final paintedText = renderObjectProp(
      'text',
      (RenderParagraph paragraph) => paragraph.text.toPlainText(),
    );

    testWidgets('select by state and render object props', (tester) async {
      await tester.pumpWidget(_twoContainers());

      spot<_MyContainer>()
          .withStateProp(
            prop: innerValue,
            match: (it) => it.equals('stateValue'),
          )
          .existsExactlyNTimes(2);
      spot<_MyContainer>()
          .withStateProp(prop: nullableValue, match: (it) => it.isNull())
          .existsExactlyNTimes(2);
      spot<SizedBox>()
          .withRenderObjectProp(
            prop: size,
            match: (it) => it.equals(const Size(10, 20)),
          )
          .existsOnce();
      // a widget without a fitting state or render object doesn't match
      spot<SizedBox>()
          .withStateProp(prop: innerValue, match: (it) => it.isNotNull())
          .doesNotExist();
      spot<SizedBox>()
          .withRenderObjectProp(
            prop: paintedText,
            match: (it) => it.isNotNull(),
          )
          .doesNotExist();
    });

    testWidgets('assert nullable state props', (tester) async {
      await tester.pumpWidget(_twoContainers());

      spot<_MyContainer>().first().existsOnce().hasStateProp(
        prop: nullableValue,
        match: (it) => it.isNull(),
      );
    });

    testWidgets('a widget without State fails the check', (tester) async {
      await tester.pumpWidget(_twoContainers());
      final sizedBox = spot<SizedBox>().existsOnce();

      expect(
        () {
          sizedBox.hasStateProp(
            prop: innerValue,
            match: (it) => it.isNotNull(),
          );
        },
        throwsA(
          isA<PropertyCheckFailure>().having(
            (e) => e.message,
            'message',
            "Failed to match widget: SizedBox with state prop 'innerValue' "
                'that: is not null, actual: a SizedBox without State, '
                'not a _MyContainerState',
          ),
        ),
      );
      expect(
        () => sizedBox.getStateProp(innerValue),
        throwsA(isA<TestFailure>()),
      );
    });

    testWidgets('a render object of another type fails the check', (
      tester,
    ) async {
      await tester.pumpWidget(_twoContainers());
      final sizedBox = spot<SizedBox>().existsOnce();

      expect(
        () {
          sizedBox.hasRenderObjectProp(
            prop: paintedText,
            match: (it) => it.equals('a'),
          );
        },
        throwsA(
          isA<PropertyCheckFailure>().having(
            (e) => e.message,
            'message',
            contains(
              "SizedBox with render object prop 'text' that: equals 'a', "
              'actual: a RenderConstrainedBox, not a RenderParagraph',
            ),
          ),
        ),
      );
      expect(
        () => sizedBox.getRenderObjectProp(paintedText),
        throwsA(isA<TestFailure>()),
      );
    });

    testWidgets('a throwing getter fails the check', (tester) async {
      await tester.pumpWidget(_twoContainers());
      final throwing = widgetProp<SizedBox, double>('width', _throwBoom);

      expect(
        () {
          spot<SizedBox>().existsOnce().hasWidgetProp(
            prop: throwing,
            match: (it) => it.equals(10),
          );
        },
        throwsA(
          isA<PropertyCheckFailure>().having(
            (e) => e.message,
            'message',
            contains("actual: prop 'width' threw Bad state: boom"),
          ),
        ),
      );
      spot<SizedBox>()
          .withWidgetProp(prop: throwing, match: (it) => it.equals(10))
          .doesNotExist();
    });

    testWidgets('a throwing getter keeps its stack trace', (tester) async {
      await tester.pumpWidget(_twoContainers());
      final throwing = widgetProp<SizedBox, double>('width', _throwBoom);

      StackTrace? trace;
      try {
        spot<SizedBox>().existsOnce().hasWidgetProp(
          prop: throwing,
          match: (it) => it.equals(10),
        );
      } on PropertyCheckFailure catch (_, stackTrace) {
        trace = stackTrace;
      }
      expect(trace.toString(), contains('_throwBoom'));
    });

    testWidgets('a throwing condition keeps its stack trace', (tester) async {
      await tester.pumpWidget(_twoContainers());
      final width = widgetProp('width', (SizedBox w) => w.width);

      StackTrace? trace;
      String? message;
      try {
        spot<SizedBox>().existsOnce().hasWidgetProp(
          prop: width,
          match: (it) {
            it.satisfies('is fine', (_) => _throwBoom(const SizedBox()) > 0);
          },
        );
      } on PropertyCheckFailure catch (e, stackTrace) {
        trace = stackTrace;
        message = e.message;
      }
      expect(message, contains("that: is fine, actual: Bad state: boom"));
      expect(trace.toString(), contains('_throwBoom'));
    });

    testWidgets('a nested failure names the path and the actual value', (
      tester,
    ) async {
      await tester.pumpWidget(_twoContainers());
      final state = stateProp('state', (_MyContainerState s) => s);

      expect(
        () {
          spot<_MyContainer>().first().existsOnce().hasStateProp(
            prop: state,
            match: (it) {
              it.has((s) => s.innerValue, 'innerValue').equals('other');
            },
          );
        },
        throwsA(
          isA<PropertyCheckFailure>()
              .having(
                (e) => e.message,
                'message',
                "Failed to match widget: _MyContainer with state prop 'state' "
                    "that: has innerValue that: equals 'other', "
                    "actual: 'stateValue'",
              )
              .having(
                (e) => e.matcherDescription,
                'matcherDescription',
                "state prop 'state' that: has innerValue that: equals 'other'",
              ),
        ),
      );
    });

    testWidgets('all() reports the condition of the failing matcher', (
      tester,
    ) async {
      await tester.pumpWidget(_twoContainers());

      expect(
        () {
          spot<_MyContainer>().existsAtLeastOnce().all((it) {
            it.hasStateProp(prop: nullableValue, match: (it) => it.isNotNull());
          });
        },
        throwsA(
          isA<TestFailure>().having(
            (e) => e.message,
            'message',
            contains(
              "Expected that all candidates fulfill matcher "
              "'state prop 'nullableValue' that: is not null', "
              'but only 0 of 2 did.',
            ),
          ),
        ),
      );
    });

    testWidgets('a cascaded failure reports only the failing clause', (
      tester,
    ) async {
      await tester.pumpWidget(_twoContainers());
      final size = renderObjectProp('size', (RenderBox box) => box.size);

      expect(
        () {
          spot<SizedBox>().existsOnce().hasRenderObjectProp(
            prop: size,
            match: (it) {
              it
                ..has((s) => s.width, 'width').equals(10)
                ..has((s) => s.height, 'height').equals(99);
            },
          );
        },
        throwsA(
          isA<PropertyCheckFailure>().having(
            (e) => e.message,
            'message',
            allOf(
              contains('that: has height that: equals <99'),
              isNot(contains('has width')),
              contains('actual: <20'),
            ),
          ),
        ),
      );
    });

    testWidgets('a State of another type fails the check', (tester) async {
      await tester.pumpWidget(_twoContainers());
      final otherState = stateProp('value', (_OtherState s) => s.value);

      spot<_MyContainer>()
          .withStateProp(prop: otherState, match: (it) => it.isNotNull())
          .doesNotExist();
      expect(
        () {
          spot<_MyContainer>().first().existsOnce().hasStateProp(
            prop: otherState,
            match: (it) => it.isNotNull(),
          );
        },
        throwsA(
          isA<PropertyCheckFailure>().having(
            (e) => e.message,
            'message',
            contains('actual: a _MyContainerState, not a _OtherState'),
          ),
        ),
      );
    });
  });
}

Widget _twoContainers() {
  return const Directionality(
    textDirection: TextDirection.ltr,
    child: Column(
      children: [
        SizedBox(width: 10, height: 20),
        Expanded(child: _MyContainer(color: Color(0xFF000000))),
        Expanded(child: _MyContainer(color: Color(0xFFFFFFFF))),
      ],
    ),
  );
}

class _MyContainer extends StatefulWidget {
  const _MyContainer({required this.color});

  final Color color;

  @override
  State<_MyContainer> createState() => _MyContainerState();
}

class _MyContainerState extends State<_MyContainer> {
  final innerValue = 'stateValue';
  final String? nullableValue = null;
  @override
  Widget build(BuildContext context) {
    return Placeholder(color: widget.color);
  }
}

double _throwBoom(SizedBox _) {
  throw StateError('boom');
}

// never created, only the type a prop can ask for
class _OtherState extends State<_MyContainer> {
  final value = 1;
  @override
  Widget build(BuildContext context) {
    return const SizedBox();
  }
}

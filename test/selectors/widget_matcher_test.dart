import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';

import '../util/test_app.dart';

void main() {
  testWidgets('WidgetMatcher public API', (tester) async {
    await tester.pumpWidget(const TestApp(home: SizedBox()));
    final app = spot<TestApp>();
    final snapshot = app.snapshot();
    final WidgetMatcher<TestApp> matcher = snapshot.single;
    final TestApp widget = matcher.widget;
    expect(widget, isA<TestApp>());
    final Element element = matcher.element;
    expect(element, isA<Element>());
    final WidgetSelector<TestApp> selector = matcher.selector;
    expect(selector, isA<WidgetSelector<TestApp>>());
    final WidgetMatcher<TestApp> hasWidgetProp = matcher.hasWidgetProp(
      prop: widgetProp('null', _getNullWidgetProp),
      match: (it) => it
          .has((Widget widget) => widget.toStringDeep(), 'toStringDeep')
          .isNull(),
    );
    expect(hasWidgetProp, isA<WidgetMatcher<TestApp>>());

    final Widget? getWidgetProp = matcher.getWidgetProp(
      widgetProp('null', _getNullWidgetProp),
    );
    expect(getWidgetProp, isNull);

    final WidgetMatcher<TestApp> hasElementProp = matcher.hasElementProp(
      prop: elementProp('null', _getNullWidgetProp),
      match: (it) => it
          .has((Widget widget) => widget.toStringDeep(), 'toStringDeep')
          .isNull(),
    );
    expect(hasElementProp, isA<WidgetMatcher<TestApp>>());

    final Widget? getElementProp = matcher.getElementProp(
      elementProp('null', _getNullWidgetProp),
    );
    expect(getElementProp, isNull);

    final WidgetMatcher<TestApp> hasRenderObjectProp = matcher
        .hasRenderObjectProp(
          prop: renderObjectProp('null', _getNullWidgetProp),
          match: (it) => it
              .has((Widget widget) => widget.toStringDeep(), 'toStringDeep')
              .isNull(),
        );
    expect(hasRenderObjectProp, isA<WidgetMatcher<TestApp>>());

    final Widget? getRenderObjectProp = matcher.getRenderObjectProp(
      renderObjectProp('null', _getNullWidgetProp),
    );
    expect(getRenderObjectProp, isNull);
  });

  testWidgets('MultiWidgetMatcher public API', (tester) async {
    await tester.pumpWidget(const TestApp(home: SizedBox()));
    final app = spot<TestApp>();
    final snapshot = app.snapshot();
    final MultiWidgetMatcher<TestApp> matcher = snapshot.multi;

    final List<Widget> widgets = matcher.widgets;
    expect(widgets, isA<List<Widget>>());
    expect(widgets, hasLength(1));
    final List<Element> elements = matcher.elements;
    expect(elements, isA<List<Element>>());
    expect(elements, hasLength(1));
    final WidgetSelector<TestApp> selectors = matcher.selector;
    expect(selectors, isA<WidgetSelector<TestApp>>());
    final List<WidgetMatcher<TestApp>> discovered = matcher.discovered;
    expect(discovered, isA<List<WidgetMatcher<TestApp>>>());
    expect(discovered, hasLength(1));

    final MultiWidgetMatcher<TestApp> all = matcher.all((
      WidgetMatcher<TestApp> widget,
    ) {
      widget.hasWidgetProp(
        prop: widgetProp('null', _getNullWidgetProp),
        match: (it) => it
            .has((Widget widget) => widget.toStringDeep(), 'toStringDeep')
            .isNull(),
      );
    });
    expect(all, isA<MultiWidgetMatcher<TestApp>>());

    final MultiWidgetMatcher<TestApp> any = matcher.any((
      WidgetMatcher<TestApp> widget,
    ) {
      widget.hasWidgetProp(
        prop: widgetProp('null', _getNullWidgetProp),
        match: (it) => it
            .has((Widget widget) => widget.toStringDeep(), 'toStringDeep')
            .isNull(),
      );
    });
    expect(any, isA<MultiWidgetMatcher<TestApp>>());
  });
}

/// A function that returns a `Widget?` with the static value null
///
/// It is useful to test nullable support in the API
Widget? Function(Object?) _getNullWidgetProp = (any) => null;

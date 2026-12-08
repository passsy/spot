// ignore_for_file: prefer_const_constructors

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot/src/checks/checks_nullability.dart';

import '../util/test_app.dart';

void main() {
  group('match custom property', () {
    final checkedCheckbox = TestApp(
      home: Center(child: _Checkbox(value: true, dimension: 48)),
    );

    final uncheckedCheckbox = TestApp(
      home: Center(child: _Checkbox(value: false, dimension: 40)),
    );

    final undecidedCheckbox = TestApp(
      home: Center(child: _Checkbox(value: null, dimension: 48)),
    );

    final uncheckedPaddedCheckbox = TestApp(
      home: Center(child: _Checkbox(value: false, dimension: 48)),
    );
    final checkbox = spot<_Checkbox>();

    testWidgets('hasProp elementSelector', (widgetTester) async {
      await widgetTester.pumpWidget(checkedCheckbox);
      checkbox.existsOnce().hasProp(
        elementSelector: (e) => e.context.nest(
          () => ['_Checkbox', 'value'],
          (e) => Extracted.value((e.widget as _Checkbox).value),
        ),
        match: (it) => it.equals(true),
      );

      await widgetTester.pumpWidget(uncheckedCheckbox);
      checkbox.existsOnce().hasProp(
        elementSelector: (e) => e.context.nest(
          () => ['_Checkbox', 'value'],
          (e) => Extracted.value((e.widget as _Checkbox).value),
        ),
        match: (it) => it.equals(false),
      );
    });

    testWidgets('hasProp widgetSelector', (widgetTester) async {
      await widgetTester.pumpWidget(checkedCheckbox);
      checkbox.existsOnce().hasProp(
        widgetSelector: (widget) => widget.context.nest(
          () => ['value'],
          (widget) => Extracted.value(widget.value),
        ),
        match: (it) => it.equals(true),
      );
      await widgetTester.pumpWidget(uncheckedCheckbox);
      checkbox.existsOnce().hasProp(
        widgetSelector: (widget) => widget.context.nest(
          () => ['value'],
          (widget) => Extracted.value(widget.value),
        ),
        match: (it) => it.equals(false),
      );
    });

    testWidgets('hasWidgetProp', (widgetTester) async {
      await widgetTester.pumpWidget(checkedCheckbox);

      checkbox.existsOnce().hasWidgetProp(
        prop: widgetProp('value', (widget) => widget.value),
        match: (value) => value.isTrue(),
      );
      checkbox.existsOnce().hasWidgetProp(
        prop: widgetProp('value', (widget) => widget.value),
        match: (value) => value.isTrue(),
      );
      await widgetTester.pumpWidget(uncheckedCheckbox);

      checkbox.existsOnce().hasWidgetProp(
        prop: widgetProp('value', (widget) => widget.value),
        match: (value) => value.isFalse(),
      );
    });

    testWidgets('hasElementProp', (widgetTester) async {
      await widgetTester.pumpWidget(checkedCheckbox);
      checkbox.existsOnce().hasElementProp(
        prop: elementProp('value', (e) => (e.widget as _Checkbox).value),
        match: (it) => it.equals(true),
      );
      await widgetTester.pumpWidget(uncheckedCheckbox);
      checkbox.existsOnce().hasElementProp(
        prop: elementProp('value', (e) => (e.widget as _Checkbox).value),
        match: (it) => it.isFalse(),
      );
    });

    testWidgets('hasRenderObjectProp', (widgetTester) async {
      await widgetTester.pumpWidget(checkedCheckbox);
      final isComplexProp = renderObjectProp<bool?, RenderCustomPaint>(
        'isComplex',
        (r) => r.isComplex,
      );
      checkbox.spot<CustomPaint>().existsOnce().hasRenderObjectProp(
        prop: isComplexProp,
        match: (it) => it.isFalse(),
      );
    });

    testWidgets('whereRenderObjectProp', (widgetTester) async {
      await widgetTester.pumpWidget(uncheckedCheckbox);
      final height = renderObjectProp<double, RenderBox>(
        'height',
        (r) => r.size.height,
      );
      checkbox
          .whereRenderObjectProp(height, (value) => value == 40.0)
          .existsOnce();
      await widgetTester.pumpWidget(uncheckedPaddedCheckbox);
      checkbox
          .whereRenderObjectProp(height, (value) => value == 48.0)
          .existsOnce();
    });

    testWidgets('whereWidget', (widgetTester) async {
      await widgetTester.pumpWidget(checkedCheckbox);
      checkbox
          .whereWidget(
            (widget) => widget.value == true,
            description: 'isChecked',
          )
          .existsOnce();
      await widgetTester.pumpWidget(uncheckedCheckbox);
      checkbox
          .whereWidget(
            (widget) => widget.value == false,
            description: 'isChecked',
          )
          .existsOnce();
    });

    testWidgets('whereWidgetProp', (widgetTester) async {
      await widgetTester.pumpWidget(checkedCheckbox);
      checkbox
          .whereWidgetProp(
            widgetProp('isChecked', (widget) => widget.value),
            (value) => value == true,
          )
          .existsOnce();
      await widgetTester.pumpWidget(uncheckedCheckbox);
      checkbox
          .whereWidgetProp(
            widgetProp('isChecked', (widget) => widget.value),
            (value) => value == false,
          )
          .existsOnce();
    });

    testWidgets('whereElement', (widgetTester) async {
      await widgetTester.pumpWidget(checkedCheckbox);
      checkbox
          .whereElement(
            (el) => (el.widget as _Checkbox).value == true,
            description: 'is checked',
          )
          .existsOnce();
      await widgetTester.pumpWidget(uncheckedCheckbox);
      checkbox
          .whereElement(
            (el) => (el.widget as _Checkbox).value == false,
            description: 'is not checked',
          )
          .existsOnce();
    });

    testWidgets('whereElementProp', (widgetTester) async {
      final isChecked = elementProp(
        'isChecked',
        (e) => (e.widget as _Checkbox).value,
      );
      await widgetTester.pumpWidget(checkedCheckbox);
      checkbox
          .whereElementProp(isChecked, (checked) => checked == true)
          .existsOnce();
      await widgetTester.pumpWidget(uncheckedCheckbox);
      checkbox
          .whereElementProp(isChecked, (checked) => checked == false)
          .existsOnce();
    });

    testWidgets('extracted hasCheckedValue', (widgetTester) async {
      await widgetTester.pumpWidget(checkedCheckbox);
      checkbox.existsOnce().hasCheckedValue(true);
      expect(checkbox.snapshotWidget().value, isTrue);
      await widgetTester.pumpWidget(uncheckedCheckbox);
      checkbox.existsOnce().hasCheckedValue(false);
      expect(checkbox.snapshotWidget().value, isFalse);
    });

    testWidgets('extracted hasCheckedValueWhere', (widgetTester) async {
      await widgetTester.pumpWidget(checkedCheckbox);
      checkbox.existsOnce().hasCheckedValueWhere((it) => it.isTrue());
      await widgetTester.pumpWidget(uncheckedCheckbox);
      checkbox.existsOnce().hasCheckedValueWhere((it) => it.isFalse());
      await widgetTester.pumpWidget(undecidedCheckbox);
      checkbox.existsOnce().hasCheckedValueWhere((it) => it.isNull());
    });
  });
}

extension on WidgetMatcher<_Checkbox> {
  WidgetMatcher<_Checkbox> hasCheckedValue(bool? checked) {
    return hasWidgetProp(
      prop: widgetProp('value', (w) => w.value),
      match: (it) => it.revealNullability().equals(checked),
    );
  }

  WidgetMatcher<_Checkbox> hasCheckedValueWhere(MatchProp<bool> match) {
    return hasWidgetProp(
      prop: widgetProp('value', (w) => w.value),
      match: match.hideNullability(),
    );
  }
}

/// A widgets-layer stand-in for Material's Checkbox: a tristate [value] painted in a square of [dimension].
class _Checkbox extends StatelessWidget {
  const _Checkbox({required this.value, required this.dimension});

  final bool? value;
  final double dimension;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(dimension: dimension, child: CustomPaint());
  }
}

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

final _value = widgetProp<Slider, double?>('value', (widget) => widget.value);
final _min = widgetProp<Slider, double?>('min', (widget) => widget.min);
final _max = widgetProp<Slider, double?>('max', (widget) => widget.max);
final _divisions = widgetProp<Slider, int?>(
  'divisions',
  (widget) => widget.divisions,
);
final _label = widgetProp<Slider, String?>('label', (widget) => widget.label);
final _enabled = widgetProp<Slider, bool?>(
  'enabled',
  (widget) => widget.onChanged != null,
);

/// Filters [Slider]s by their value, label and whether they are enabled.
extension SliderSelector on WidgetSelector<Slider> {
  /// Finds the [Slider]s set to exactly [value].
  ///
  /// ```dart
  /// spot<Slider>().withValue(0.5).existsOnce();
  /// ```
  @useResult
  WidgetSelector<Slider> withValue(double value) {
    return withWidgetProp(prop: _value, match: equalsOrNull(value));
  }

  /// Finds the [Slider]s whose value matches [match].
  ///
  /// ```dart
  /// spot<Slider>().whereValue((it) => it.isGreaterThan(0.5)).existsOnce();
  /// ```
  @useResult
  WidgetSelector<Slider> whereValue(MatchProp<double> match) {
    return withWidgetProp(prop: _value, match: match);
  }

  /// Finds the [Slider]s that show [label] in their value indicator.
  @useResult
  WidgetSelector<Slider> withLabel(String label) {
    return withWidgetProp(prop: _label, match: equalsOrNull(label));
  }

  /// Finds the [Slider]s that can be dragged (`true`) or not (`false`).
  ///
  /// A slider is enabled when [Slider.onChanged] is set.
  @useResult
  WidgetSelector<Slider> withEnabled(bool enabled) {
    return withWidgetProp(prop: _enabled, match: equalsOrNull(enabled));
  }
}

/// Asserts the value, range and state of a [Slider].
extension SliderMatcher on WidgetMatcher<Slider> {
  /// Asserts that the slider is set to exactly [value].
  ///
  /// ```dart
  /// spot<Slider>().existsOnce().hasValue(0.5);
  /// ```
  WidgetMatcher<Slider> hasValue(double value) {
    return hasWidgetProp(prop: _value, match: equalsOrNull(value));
  }

  /// Asserts that the slider value matches [match].
  WidgetMatcher<Slider> hasValueWhere(MatchProp<double> match) {
    return hasWidgetProp(prop: _value, match: match);
  }

  /// The value the slider is set to.
  double getValue() => getWidgetProp(_value)!;

  /// Asserts the smallest value the slider can be set to.
  WidgetMatcher<Slider> hasMin(double min) {
    return hasWidgetProp(prop: _min, match: equalsOrNull(min));
  }

  /// Asserts the largest value the slider can be set to.
  WidgetMatcher<Slider> hasMax(double max) {
    return hasWidgetProp(prop: _max, match: equalsOrNull(max));
  }

  /// Asserts the number of discrete steps, `null` for a continuous slider.
  WidgetMatcher<Slider> hasDivisions(int? divisions) {
    return hasWidgetProp(prop: _divisions, match: equalsOrNull(divisions));
  }

  /// Asserts the text of the value indicator, `null` when it has none.
  WidgetMatcher<Slider> hasLabel(String? label) {
    return hasWidgetProp(prop: _label, match: equalsOrNull(label));
  }

  /// The text of the value indicator, `null` when it has none.
  String? getLabel() => getWidgetProp(_label);

  /// Asserts that the slider can be dragged, because [Slider.onChanged] is
  /// set.
  WidgetMatcher<Slider> isEnabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isTrue());
  }

  /// Asserts that the slider can't be dragged, because [Slider.onChanged] is
  /// `null`.
  WidgetMatcher<Slider> isDisabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isFalse());
  }
}

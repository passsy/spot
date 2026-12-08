// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

final _values = widgetProp<RangeSlider, RangeValues?>(
  'values',
  (widget) => widget.values,
);
final _min = widgetProp<RangeSlider, double?>('min', (widget) => widget.min);
final _max = widgetProp<RangeSlider, double?>('max', (widget) => widget.max);
final _divisions = widgetProp<RangeSlider, int?>(
  'divisions',
  (widget) => widget.divisions,
);
final _labels = widgetProp<RangeSlider, RangeLabels?>(
  'labels',
  (widget) => widget.labels,
);
final _enabled = widgetProp<RangeSlider, bool?>(
  'enabled',
  (widget) => widget.onChanged != null,
);

/// Filters [RangeSlider]s by their values, labels and whether they are
/// enabled.
extension RangeSliderSelector on WidgetSelector<RangeSlider> {
  /// Finds the [RangeSlider]s set to exactly [values].
  ///
  /// ```dart
  /// spot<RangeSlider>().withValues(const RangeValues(20, 80)).existsOnce();
  /// ```
  @useResult
  WidgetSelector<RangeSlider> withValues(RangeValues values) {
    return withWidgetProp(prop: _values, match: equalsOrNull(values));
  }

  /// Finds the [RangeSlider]s whose values match [match].
  ///
  /// ```dart
  /// spot<RangeSlider>()
  ///     .whereValues((it) => it.has((v) => v.start, 'start').equals(20))
  ///     .existsOnce();
  /// ```
  @useResult
  WidgetSelector<RangeSlider> whereValues(MatchProp<RangeValues> match) {
    return withWidgetProp(prop: _values, match: match);
  }

  /// Finds the [RangeSlider]s that show [labels] in their value indicators.
  @useResult
  WidgetSelector<RangeSlider> withLabels(RangeLabels labels) {
    return withWidgetProp(prop: _labels, match: equalsOrNull(labels));
  }

  /// Finds the [RangeSlider]s that can be dragged (`true`) or not (`false`).
  ///
  /// A range slider is enabled when [RangeSlider.onChanged] is set.
  @useResult
  WidgetSelector<RangeSlider> withEnabled(bool enabled) {
    return withWidgetProp(prop: _enabled, match: equalsOrNull(enabled));
  }
}

/// Asserts the values, range and state of a [RangeSlider].
extension RangeSliderMatcher on WidgetMatcher<RangeSlider> {
  /// Asserts that the range slider is set to exactly [values].
  ///
  /// ```dart
  /// spot<RangeSlider>().existsOnce().hasValues(const RangeValues(20, 80));
  /// ```
  WidgetMatcher<RangeSlider> hasValues(RangeValues values) {
    return hasWidgetProp(prop: _values, match: equalsOrNull(values));
  }

  /// Asserts that the values of the range slider match [match].
  WidgetMatcher<RangeSlider> hasValuesWhere(MatchProp<RangeValues> match) {
    return hasWidgetProp(prop: _values, match: match);
  }

  /// The start and end value the range slider is set to.
  RangeValues getValues() => getWidgetProp(_values)!;

  /// Asserts the smallest value the range slider can be set to.
  WidgetMatcher<RangeSlider> hasMin(double min) {
    return hasWidgetProp(prop: _min, match: equalsOrNull(min));
  }

  /// Asserts the largest value the range slider can be set to.
  WidgetMatcher<RangeSlider> hasMax(double max) {
    return hasWidgetProp(prop: _max, match: equalsOrNull(max));
  }

  /// Asserts the number of discrete steps, `null` for a continuous range
  /// slider.
  WidgetMatcher<RangeSlider> hasDivisions(int? divisions) {
    return hasWidgetProp(prop: _divisions, match: equalsOrNull(divisions));
  }

  /// Asserts the texts of the value indicators, `null` when it has none.
  WidgetMatcher<RangeSlider> hasLabels(RangeLabels? labels) {
    return hasWidgetProp(prop: _labels, match: equalsOrNull(labels));
  }

  /// The texts of the value indicators, `null` when it has none.
  RangeLabels? getLabels() => getWidgetProp(_labels);

  /// Asserts that the range slider can be dragged, because
  /// [RangeSlider.onChanged] is set.
  WidgetMatcher<RangeSlider> isEnabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isTrue());
  }

  /// Asserts that the range slider can't be dragged, because
  /// [RangeSlider.onChanged] is `null`.
  WidgetMatcher<RangeSlider> isDisabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isFalse());
  }
}

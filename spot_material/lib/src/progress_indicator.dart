// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

// Functions, not fields, so each prop is typed to the selected subclass W.
NamedWidgetProp<W, double?> _value<W extends ProgressIndicator>() {
  return widgetProp<W, double?>('value', (widget) => widget.value);
}

NamedWidgetProp<W, bool?> _determinate<W extends ProgressIndicator>() {
  return widgetProp<W, bool?>('determinate', (widget) => widget.value != null);
}

NamedWidgetProp<W, String?> _semanticsLabel<W extends ProgressIndicator>() {
  return widgetProp<W, String?>(
    'semanticsLabel',
    (widget) => widget.semanticsLabel,
  );
}

/// Filters progress indicators, such as [CircularProgressIndicator] and
/// [LinearProgressIndicator], by their progress.
extension ProgressIndicatorSelector<W extends ProgressIndicator>
    on WidgetSelector<W> {
  /// Finds the indicators that show exactly [value] progress, from 0.0 to
  /// 1.0, or that are indeterminate when [value] is `null`.
  ///
  /// ```dart
  /// spot<LinearProgressIndicator>().withValue(0.5).existsOnce();
  /// ```
  @useResult
  WidgetSelector<W> withValue(double? value) {
    return withWidgetProp(prop: _value<W>(), match: equalsOrNull(value));
  }

  /// Finds the determinate indicators whose value matches [match].
  ///
  /// ```dart
  /// spot<CircularProgressIndicator>()
  ///     .whereValue((it) => it.isGreaterThan(0.5))
  ///     .existsOnce();
  /// ```
  @useResult
  WidgetSelector<W> whereValue(MatchProp<double> match) {
    return withWidgetProp(prop: _value<W>(), match: match);
  }

  /// Finds the indicators that show a known progress (`true`) or spin
  /// without one (`false`).
  @useResult
  WidgetSelector<W> withDeterminate(bool determinate) {
    return withWidgetProp(
      prop: _determinate<W>(),
      match: equalsOrNull(determinate),
    );
  }

  /// Finds the indicators that screen readers announce as [semanticsLabel].
  @useResult
  WidgetSelector<W> withSemanticsLabel(String semanticsLabel) {
    return withWidgetProp(
      prop: _semanticsLabel<W>(),
      match: equalsOrNull(semanticsLabel),
    );
  }
}

/// Asserts the progress of a progress indicator, such as
/// [CircularProgressIndicator] and [LinearProgressIndicator].
extension ProgressIndicatorMatcher<W extends ProgressIndicator>
    on WidgetMatcher<W> {
  /// Asserts that the indicator shows exactly [value] progress, or that it is
  /// indeterminate when [value] is `null`.
  ///
  /// ```dart
  /// spot<LinearProgressIndicator>().existsOnce().hasValue(0.5);
  /// ```
  WidgetMatcher<W> hasValue(double? value) {
    return hasWidgetProp(prop: _value<W>(), match: equalsOrNull(value));
  }

  /// Asserts that the indicator is determinate and its value matches [match].
  WidgetMatcher<W> hasValueWhere(MatchProp<double> match) {
    return hasWidgetProp(prop: _value<W>(), match: match);
  }

  /// The progress from 0.0 to 1.0, `null` when indeterminate.
  double? getValue() => getWidgetProp(_value<W>());

  /// Asserts that the indicator shows a known progress, its value is set.
  WidgetMatcher<W> isDeterminate() {
    return hasWidgetProp(prop: _determinate<W>(), match: (it) => it.isTrue());
  }

  /// Asserts that the indicator spins without a known progress, its value is
  /// `null`.
  ///
  /// ```dart
  /// spot<CircularProgressIndicator>().existsOnce().isIndeterminate();
  /// ```
  WidgetMatcher<W> isIndeterminate() {
    return hasWidgetProp(prop: _determinate<W>(), match: (it) => it.isFalse());
  }

  /// Asserts the label screen readers announce, `null` when it has none.
  WidgetMatcher<W> hasSemanticsLabel(String? semanticsLabel) {
    return hasWidgetProp(
      prop: _semanticsLabel<W>(),
      match: equalsOrNull(semanticsLabel),
    );
  }
}

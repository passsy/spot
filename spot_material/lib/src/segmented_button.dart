// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

NamedWidgetProp<SegmentedButton<T>, Set<T>?> _selected<T>() {
  return widgetProp('selected', (widget) => widget.selected);
}

NamedWidgetProp<SegmentedButton<T>, bool?> _enabled<T>() {
  return widgetProp('enabled', (widget) => widget.onSelectionChanged != null);
}

/// Filters [SegmentedButton]s by their selected values and whether they are
/// enabled.
///
/// spot compares the exact widget type, so name the value type of the
/// segments: `spot<SegmentedButton<Size>>()`, not `spot<SegmentedButton>()`.
extension SegmentedButtonSelector<T> on WidgetSelector<SegmentedButton<T>> {
  /// Finds the [SegmentedButton]s whose selected values are exactly
  /// [selected], in any order.
  ///
  /// ```dart
  /// spot<SegmentedButton<Size>>().withSelected({Size.m}).existsOnce();
  /// ```
  @useResult
  WidgetSelector<SegmentedButton<T>> withSelected(Set<T> selected) {
    return withWidgetProp(
      prop: _selected<T>(),
      match: (it) => it.unorderedEquals(selected),
    );
  }

  /// Finds the [SegmentedButton]s whose selected values match [match].
  ///
  /// ```dart
  /// spot<SegmentedButton<Size>>()
  ///     .whereSelected((it) => it.contains(Size.m))
  ///     .existsOnce();
  /// ```
  @useResult
  WidgetSelector<SegmentedButton<T>> whereSelected(MatchProp<Set<T>> match) {
    return withWidgetProp(prop: _selected<T>(), match: match);
  }

  /// Finds the [SegmentedButton]s that react to taps (`true`) or not
  /// (`false`).
  ///
  /// A segmented button is enabled when
  /// [SegmentedButton.onSelectionChanged] is set. A single segment can still
  /// be disabled with [ButtonSegment.enabled].
  @useResult
  WidgetSelector<SegmentedButton<T>> withEnabled(bool enabled) {
    return withWidgetProp(prop: _enabled<T>(), match: equalsOrNull(enabled));
  }
}

/// Asserts the selected values and state of a [SegmentedButton].
extension SegmentedButtonMatcher<T> on WidgetMatcher<SegmentedButton<T>> {
  /// Asserts that the selected values are exactly [selected], in any order.
  ///
  /// ```dart
  /// spot<SegmentedButton<Size>>().existsOnce().hasSelected({Size.m});
  /// ```
  WidgetMatcher<SegmentedButton<T>> hasSelected(Set<T> selected) {
    return hasWidgetProp(
      prop: _selected<T>(),
      match: (it) => it.unorderedEquals(selected),
    );
  }

  /// Asserts that the selected values match [match].
  WidgetMatcher<SegmentedButton<T>> hasSelectedWhere(MatchProp<Set<T>> match) {
    return hasWidgetProp(prop: _selected<T>(), match: match);
  }

  /// The values of the selected segments.
  Set<T> getSelected() => getWidgetProp(_selected<T>())!;

  /// Asserts that the segmented button reacts to taps, because
  /// [SegmentedButton.onSelectionChanged] is set.
  WidgetMatcher<SegmentedButton<T>> isEnabled() {
    return hasWidgetProp(prop: _enabled<T>(), match: (it) => it.isTrue());
  }

  /// Asserts that the segmented button ignores taps, because
  /// [SegmentedButton.onSelectionChanged] is `null`.
  WidgetMatcher<SegmentedButton<T>> isDisabled() {
    return hasWidgetProp(prop: _enabled<T>(), match: (it) => it.isFalse());
  }
}

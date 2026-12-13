// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

final _selected = widgetProp<ToggleButtons, List<bool>?>(
  'isSelected',
  (widget) => widget.isSelected,
);
final _enabled = widgetProp<ToggleButtons, bool?>(
  'enabled',
  (widget) => widget.onPressed != null,
);

/// Filters [ToggleButtons] by which buttons are selected and whether they are
/// enabled.
extension ToggleButtonsSelector on WidgetSelector<ToggleButtons> {
  /// Finds the [ToggleButtons] whose [ToggleButtons.isSelected] equals
  /// [selected], one entry per button.
  ///
  /// ```dart
  /// spot<ToggleButtons>().withSelected([true, false, false]).existsOnce();
  /// ```
  @useResult
  WidgetSelector<ToggleButtons> withSelected(List<bool> selected) {
    return withWidgetProp(
      prop: _selected,
      match: (it) => it.deepEquals(selected),
    );
  }

  /// Finds the [ToggleButtons] whose [ToggleButtons.isSelected] matches
  /// [match].
  ///
  /// ```dart
  /// spot<ToggleButtons>()
  ///     .whereSelected((it) => it.contains(true))
  ///     .existsOnce();
  /// ```
  @useResult
  WidgetSelector<ToggleButtons> whereSelected(MatchProp<List<bool>> match) {
    return withWidgetProp(prop: _selected, match: match);
  }

  /// Finds the [ToggleButtons] that react to taps (`true`) or not (`false`).
  ///
  /// [ToggleButtons] are enabled when [ToggleButtons.onPressed] is set.
  @useResult
  WidgetSelector<ToggleButtons> withEnabled(bool enabled) {
    return withWidgetProp(prop: _enabled, match: equalsOrNull(enabled));
  }
}

/// Asserts the selection and state of [ToggleButtons].
extension ToggleButtonsMatcher on WidgetMatcher<ToggleButtons> {
  /// Asserts that [ToggleButtons.isSelected] equals [selected], one entry per
  /// button.
  ///
  /// ```dart
  /// spot<ToggleButtons>().existsOnce().hasSelected([true, false, false]);
  /// ```
  WidgetMatcher<ToggleButtons> hasSelected(List<bool> selected) {
    return hasWidgetProp(
      prop: _selected,
      match: (it) => it.deepEquals(selected),
    );
  }

  /// Asserts that [ToggleButtons.isSelected] matches [match].
  WidgetMatcher<ToggleButtons> hasSelectedWhere(MatchProp<List<bool>> match) {
    return hasWidgetProp(prop: _selected, match: match);
  }

  /// Which buttons are selected, one entry per button.
  List<bool> getSelected() => getWidgetProp(_selected)!;

  /// Asserts that the buttons react to taps, because
  /// [ToggleButtons.onPressed] is set.
  WidgetMatcher<ToggleButtons> isEnabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isTrue());
  }

  /// Asserts that the buttons ignore taps, because [ToggleButtons.onPressed]
  /// is `null`.
  WidgetMatcher<ToggleButtons> isDisabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isFalse());
  }
}

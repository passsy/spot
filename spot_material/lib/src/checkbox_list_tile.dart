// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

final _value = widgetProp<CheckboxListTile, bool?>(
  'value',
  (widget) => widget.value,
);
final _indeterminate = widgetProp<CheckboxListTile, bool?>(
  'indeterminate',
  (widget) => widget.value == null,
);
final _enabled = widgetProp<CheckboxListTile, bool?>(
  'enabled',
  (widget) => widget.enabled ?? widget.onChanged != null,
);

/// Filters [CheckboxListTile]s by whether they are checked and enabled.
///
/// To find a tile by its text, select the text as a child:
///
/// ```dart
/// spot<CheckboxListTile>(children: [spotText('Wi-Fi')]).existsOnce();
/// ```
extension CheckboxListTileSelector on WidgetSelector<CheckboxListTile> {
  /// Finds the tiles that are checked (`true`) or unchecked (`false`).
  ///
  /// An indeterminate tile, a tristate one with value `null`, matches
  /// neither. Use [withIndeterminate] for it.
  ///
  /// ```dart
  /// spot<CheckboxListTile>().withChecked(true).spotText('Wi-Fi').existsOnce();
  /// ```
  @useResult
  WidgetSelector<CheckboxListTile> withChecked(bool checked) {
    return withWidgetProp(prop: _value, match: equalsOrNull(checked));
  }

  /// Finds the tristate tiles that are indeterminate (`true`), because their
  /// [CheckboxListTile.value] is `null`, or the ones that are not (`false`).
  @useResult
  WidgetSelector<CheckboxListTile> withIndeterminate(bool indeterminate) {
    return withWidgetProp(
      prop: _indeterminate,
      match: equalsOrNull(indeterminate),
    );
  }

  /// Finds the tiles that react to taps (`true`) or not (`false`).
  ///
  /// A tile is enabled when [CheckboxListTile.enabled] is `true`, or, when it
  /// is not set, when [CheckboxListTile.onChanged] is set.
  @useResult
  WidgetSelector<CheckboxListTile> withEnabled(bool enabled) {
    return withWidgetProp(prop: _enabled, match: equalsOrNull(enabled));
  }
}

/// Asserts the state of a [CheckboxListTile].
extension CheckboxListTileMatcher on WidgetMatcher<CheckboxListTile> {
  /// Asserts that the tile is checked.
  ///
  /// ```dart
  /// spot<CheckboxListTile>(children: [spotText('Wi-Fi')])
  ///     .existsOnce()
  ///     .isChecked();
  /// ```
  WidgetMatcher<CheckboxListTile> isChecked() {
    return hasWidgetProp(prop: _value, match: (it) => it.isTrue());
  }

  /// Asserts that the tile is unchecked: its value is `false`.
  ///
  /// An indeterminate tile is not unchecked, use [isIndeterminate].
  WidgetMatcher<CheckboxListTile> isNotChecked() {
    return hasWidgetProp(prop: _value, match: (it) => it.isFalse());
  }

  /// Asserts that the tristate tile is indeterminate: its value is `null`.
  WidgetMatcher<CheckboxListTile> isIndeterminate() {
    return hasWidgetProp(prop: _indeterminate, match: (it) => it.isTrue());
  }

  /// The value of the tile, `null` when it is indeterminate.
  bool? getValue() => getWidgetProp(_value);

  /// Asserts that the tile reacts to taps.
  ///
  /// It does when [CheckboxListTile.enabled] is `true`, or, when it is not
  /// set, when [CheckboxListTile.onChanged] is set.
  WidgetMatcher<CheckboxListTile> isEnabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isTrue());
  }

  /// Asserts that the tile ignores taps and greys out its content.
  WidgetMatcher<CheckboxListTile> isDisabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isFalse());
  }
}

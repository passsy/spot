// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

final _value = widgetProp<SwitchListTile, bool?>(
  'value',
  (widget) => widget.value,
);
final _enabled = widgetProp<SwitchListTile, bool?>(
  'enabled',
  (widget) => widget.onChanged != null,
);

/// Filters [SwitchListTile]s by whether they are on and enabled.
///
/// To find a tile by its text, select the text as a child:
///
/// ```dart
/// spot<SwitchListTile>(children: [spotText('Dark mode')]).existsOnce();
/// ```
extension SwitchListTileSelector on WidgetSelector<SwitchListTile> {
  /// Finds the tiles whose switch is on (`true`) or off (`false`).
  ///
  /// ```dart
  /// spot<SwitchListTile>().withValue(true).spotText('Dark mode').existsOnce();
  /// ```
  @useResult
  WidgetSelector<SwitchListTile> withValue(bool value) {
    return withWidgetProp(prop: _value, match: equalsOrNull(value));
  }

  /// Finds the tiles that react to taps (`true`) or not (`false`).
  ///
  /// A tile is enabled when [SwitchListTile.onChanged] is set.
  @useResult
  WidgetSelector<SwitchListTile> withEnabled(bool enabled) {
    return withWidgetProp(prop: _enabled, match: equalsOrNull(enabled));
  }
}

/// Asserts the state of a [SwitchListTile].
extension SwitchListTileMatcher on WidgetMatcher<SwitchListTile> {
  /// Asserts that the switch of the tile is on (`true`) or off (`false`).
  ///
  /// Prefer [isOn] or [isOff] when the expected state is fixed.
  WidgetMatcher<SwitchListTile> hasValue(bool value) {
    return hasWidgetProp(prop: _value, match: equalsOrNull(value));
  }

  /// Asserts that the switch of the tile is on.
  ///
  /// ```dart
  /// spot<SwitchListTile>(children: [spotText('Dark mode')])
  ///     .existsOnce()
  ///     .isOn();
  /// ```
  WidgetMatcher<SwitchListTile> isOn() => hasValue(true);

  /// Asserts that the switch of the tile is off.
  WidgetMatcher<SwitchListTile> isOff() => hasValue(false);

  /// Whether the switch of the tile is on.
  bool getValue() => getWidgetProp(_value)!;

  /// Asserts that the tile reacts to taps, because
  /// [SwitchListTile.onChanged] is set.
  WidgetMatcher<SwitchListTile> isEnabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isTrue());
  }

  /// Asserts that the tile ignores taps, because [SwitchListTile.onChanged]
  /// is `null`.
  WidgetMatcher<SwitchListTile> isDisabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isFalse());
  }
}

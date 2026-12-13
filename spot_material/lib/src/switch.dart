// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

final _value = widgetProp<Switch, bool?>('value', (widget) => widget.value);
final _enabled = widgetProp<Switch, bool?>(
  'enabled',
  (widget) => widget.onChanged != null,
);

/// Filters [Switch]es by whether they are on and enabled.
extension SwitchSelector on WidgetSelector<Switch> {
  /// Finds the [Switch]es that are on (`true`) or off (`false`).
  ///
  /// ```dart
  /// spot<Switch>().withValue(true).existsOnce();
  /// ```
  @useResult
  WidgetSelector<Switch> withValue(bool value) {
    return withWidgetProp(prop: _value, match: equalsOrNull(value));
  }

  /// Finds the [Switch]es that react to taps (`true`) or not (`false`).
  ///
  /// A switch is enabled when [Switch.onChanged] is set.
  @useResult
  WidgetSelector<Switch> withEnabled(bool enabled) {
    return withWidgetProp(prop: _enabled, match: equalsOrNull(enabled));
  }
}

/// Asserts the state of a [Switch].
extension SwitchMatcher on WidgetMatcher<Switch> {
  /// Asserts that the switch is on (`true`) or off (`false`).
  ///
  /// Prefer [isOn] or [isOff] when the expected state is fixed.
  WidgetMatcher<Switch> hasValue(bool value) {
    return hasWidgetProp(prop: _value, match: equalsOrNull(value));
  }

  /// Asserts that the switch is on.
  ///
  /// ```dart
  /// spot<Switch>().existsOnce().isOn();
  /// ```
  WidgetMatcher<Switch> isOn() => hasValue(true);

  /// Asserts that the switch is off.
  WidgetMatcher<Switch> isOff() => hasValue(false);

  /// Whether the switch is on.
  bool getValue() => getWidgetProp(_value)!;

  /// Asserts that the switch reacts to taps, because [Switch.onChanged] is
  /// set.
  WidgetMatcher<Switch> isEnabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isTrue());
  }

  /// Asserts that the switch ignores taps, because [Switch.onChanged] is
  /// `null`.
  WidgetMatcher<Switch> isDisabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isFalse());
  }
}

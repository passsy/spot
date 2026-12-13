// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

final _value = widgetProp<Checkbox, bool?>('value', (widget) => widget.value);
final _indeterminate = widgetProp<Checkbox, bool?>(
  'indeterminate',
  (widget) => widget.value == null,
);
final _enabled = widgetProp<Checkbox, bool?>(
  'enabled',
  (widget) => widget.onChanged != null,
);

/// Filters [Checkbox]es by whether they are checked and enabled.
extension CheckboxSelector on WidgetSelector<Checkbox> {
  /// Finds the [Checkbox]es that are checked (`true`) or unchecked (`false`).
  ///
  /// An indeterminate checkbox, a tristate one with value `null`, matches
  /// neither. Use [withIndeterminate] for it.
  ///
  /// ```dart
  /// spot<Checkbox>().withChecked(true).existsOnce();
  /// ```
  @useResult
  WidgetSelector<Checkbox> withChecked(bool checked) {
    return withWidgetProp(prop: _value, match: equalsOrNull(checked));
  }

  /// Finds the tristate [Checkbox]es that are indeterminate (`true`), because
  /// their [Checkbox.value] is `null`, or the ones that are not (`false`).
  @useResult
  WidgetSelector<Checkbox> withIndeterminate(bool indeterminate) {
    return withWidgetProp(
      prop: _indeterminate,
      match: equalsOrNull(indeterminate),
    );
  }

  /// Finds the [Checkbox]es that react to taps (`true`) or not (`false`).
  ///
  /// A checkbox is enabled when [Checkbox.onChanged] is set.
  @useResult
  WidgetSelector<Checkbox> withEnabled(bool enabled) {
    return withWidgetProp(prop: _enabled, match: equalsOrNull(enabled));
  }
}

/// Asserts the state of a [Checkbox].
extension CheckboxMatcher on WidgetMatcher<Checkbox> {
  /// Asserts that the checkbox is checked.
  ///
  /// ```dart
  /// spot<Checkbox>().existsOnce().isChecked();
  /// ```
  WidgetMatcher<Checkbox> isChecked() {
    return hasWidgetProp(prop: _value, match: (it) => it.isTrue());
  }

  /// Asserts that the checkbox is unchecked: its value is `false`.
  ///
  /// An indeterminate checkbox is not unchecked, use [isIndeterminate].
  WidgetMatcher<Checkbox> isNotChecked() {
    return hasWidgetProp(prop: _value, match: (it) => it.isFalse());
  }

  /// Asserts that the tristate checkbox is indeterminate: its value is
  /// `null`.
  WidgetMatcher<Checkbox> isIndeterminate() {
    return hasWidgetProp(prop: _indeterminate, match: (it) => it.isTrue());
  }

  /// The value of the checkbox, `null` when it is indeterminate.
  bool? getValue() => getWidgetProp(_value);

  /// Asserts that the checkbox reacts to taps, because [Checkbox.onChanged]
  /// is set.
  WidgetMatcher<Checkbox> isEnabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isTrue());
  }

  /// Asserts that the checkbox ignores taps, because [Checkbox.onChanged] is
  /// `null`.
  WidgetMatcher<Checkbox> isDisabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isFalse());
  }
}

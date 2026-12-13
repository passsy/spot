// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';
import 'package:spot_material/src/radio.dart';

NamedWidgetProp<RadioListTile<T>, T?> _value<T>() {
  return widgetProp('value', (widget) => widget.value);
}

// Read from the Radio the tile builds, it gets the group value and enabled
// state the tile derives from its RadioGroup or deprecated callbacks.
final _selected = elementProp<bool>('selected', isRadioSelected);
final _enabled = elementProp<bool>('enabled', isRadioEnabled);

/// Filters [RadioListTile]s by their value and whether they are selected and
/// enabled.
///
/// spot compares the exact widget type, so name the value type of the tiles:
/// `spot<RadioListTile<Fruit>>()`, not `spot<RadioListTile>()`.
///
/// To find a tile by its text, select the text as a child:
///
/// ```dart
/// spot<RadioListTile<Fruit>>(children: [spotText('Apple')]).existsOnce();
/// ```
extension RadioListTileSelector<T> on WidgetSelector<RadioListTile<T>> {
  /// Finds the tiles that stand for [value].
  ///
  /// ```dart
  /// spot<RadioListTile<Fruit>>().withValue(Fruit.apple).existsOnce();
  /// ```
  @useResult
  WidgetSelector<RadioListTile<T>> withValue(T value) {
    return withWidgetProp(prop: _value<T>(), match: equalsOrNull(value));
  }

  /// Finds the tiles whose value matches [match].
  @useResult
  WidgetSelector<RadioListTile<T>> whereValue(MatchProp<T> match) {
    return withWidgetProp(prop: _value<T>(), match: match);
  }

  /// Finds the tiles whose radio is selected (`true`) or not (`false`).
  ///
  /// The radio is selected when the value of the tile equals the group value
  /// of its [RadioGroup], or of the deprecated `RadioListTile.groupValue`.
  /// [RadioListTile.selected] only highlights the tile and is ignored.
  @useResult
  WidgetSelector<RadioListTile<T>> withSelected(bool selected) {
    return withElementProp(prop: _selected, match: equalsOrNull(selected));
  }

  /// Finds the tiles that react to taps (`true`) or not (`false`).
  ///
  /// A tile is enabled when [RadioListTile.enabled] is `true`, or, when it is
  /// not set, when it has a [RadioGroup] ancestor or the deprecated
  /// `RadioListTile.onChanged`.
  @useResult
  WidgetSelector<RadioListTile<T>> withEnabled(bool enabled) {
    return withElementProp(prop: _enabled, match: equalsOrNull(enabled));
  }
}

/// Asserts the value and state of a [RadioListTile].
extension RadioListTileMatcher<T> on WidgetMatcher<RadioListTile<T>> {
  /// Asserts that the tile stands for [value].
  WidgetMatcher<RadioListTile<T>> hasValue(T value) {
    return hasWidgetProp(prop: _value<T>(), match: equalsOrNull(value));
  }

  /// Asserts that the value of the tile matches [match].
  WidgetMatcher<RadioListTile<T>> hasValueWhere(MatchProp<T> match) {
    return hasWidgetProp(prop: _value<T>(), match: match);
  }

  /// The value the tile stands for, selected or not.
  T getValue() => getWidgetProp(_value<T>()) as T;

  /// Asserts that the radio of the tile is selected: the value of the tile
  /// equals the group value.
  ///
  /// [RadioListTile.selected] only highlights the tile and is ignored.
  ///
  /// ```dart
  /// spot<RadioListTile<Fruit>>(children: [spotText('Apple')])
  ///     .existsOnce()
  ///     .isSelected();
  /// ```
  WidgetMatcher<RadioListTile<T>> isSelected() {
    return hasElementProp(prop: _selected, match: (it) => it.isTrue());
  }

  /// Asserts that the radio of the tile is not selected.
  WidgetMatcher<RadioListTile<T>> isNotSelected() {
    return hasElementProp(prop: _selected, match: (it) => it.isFalse());
  }

  /// Asserts that the tile reacts to taps.
  ///
  /// It does when [RadioListTile.enabled] is `true`, or, when it is not set,
  /// when it has a [RadioGroup] ancestor or the deprecated
  /// `RadioListTile.onChanged`.
  WidgetMatcher<RadioListTile<T>> isEnabled() {
    return hasElementProp(prop: _enabled, match: (it) => it.isTrue());
  }

  /// Asserts that the tile ignores taps and greys out its content.
  WidgetMatcher<RadioListTile<T>> isDisabled() {
    return hasElementProp(prop: _enabled, match: (it) => it.isFalse());
  }
}

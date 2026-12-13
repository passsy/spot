// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

/// The element of the [RawRadio] that [element] builds.
///
/// A radio is selected when its value equals the group value of a
/// [RadioGroup] ancestor, of a `groupRegistry`, or of the deprecated
/// `groupValue`. [RawRadio] receives the one that applies, so reading it covers
/// all three. [Radio.adaptive] and [RadioListTile] build one, too.
///
/// Not exported, shared with `radio_list_tile.dart`.
StatefulElement findRawRadio(Element element) {
  StatefulElement? found;
  void visit(Element child) {
    if (found != null) {
      return;
    }
    if (child.widget is RawRadio) {
      found = child as StatefulElement;
      return;
    }
    child.visitChildren(visit);
  }

  element.visitChildren(visit);
  if (found == null) {
    throw StateError('No RawRadio below ${element.widget}');
  }
  return found!;
}

/// Whether the radio [element] builds is selected.
///
/// Not exported, shared with `radio_list_tile.dart`.
bool isRadioSelected(Element element) {
  final state = findRawRadio(element).state as ToggleableStateMixin;
  return state.value ?? false;
}

/// Whether the radio [element] builds reacts to taps.
///
/// Not exported, shared with `radio_list_tile.dart`.
bool isRadioEnabled(Element element) {
  return (findRawRadio(element).widget as RawRadio).enabled;
}

NamedWidgetProp<Radio<T>, T?> _value<T>() {
  return widgetProp('value', (widget) => widget.value);
}

final _selected = elementProp<bool>('selected', isRadioSelected);
final _enabled = elementProp<bool>('enabled', isRadioEnabled);

/// Filters [Radio]s by their value and whether they are selected and enabled.
///
/// spot compares the exact widget type, so name the value type of the radios:
/// `spot<Radio<Fruit>>()`, not `spot<Radio>()`.
extension RadioSelector<T> on WidgetSelector<Radio<T>> {
  /// Finds the [Radio]s that stand for [value].
  ///
  /// ```dart
  /// spot<Radio<Fruit>>().withValue(Fruit.apple).existsOnce().isSelected();
  /// ```
  @useResult
  WidgetSelector<Radio<T>> withValue(T value) {
    return withWidgetProp(prop: _value<T>(), match: equalsOrNull(value));
  }

  /// Finds the [Radio]s whose value matches [match].
  @useResult
  WidgetSelector<Radio<T>> whereValue(MatchProp<T> match) {
    return withWidgetProp(prop: _value<T>(), match: match);
  }

  /// Finds the [Radio]s that are selected (`true`) or not (`false`).
  ///
  /// A radio is selected when its value equals the group value of its
  /// [RadioGroup], or of the deprecated `Radio.groupValue`.
  ///
  /// ```dart
  /// spot<Radio<Fruit>>().withSelected(true).existsOnce().hasValue(Fruit.apple);
  /// ```
  @useResult
  WidgetSelector<Radio<T>> withSelected(bool selected) {
    return withElementProp(prop: _selected, match: equalsOrNull(selected));
  }

  /// Finds the [Radio]s that react to taps (`true`) or not (`false`).
  ///
  /// A radio is enabled when [Radio.enabled] is `true`, or, when it is not
  /// set, when it has a [RadioGroup] ancestor or the deprecated
  /// `Radio.onChanged`.
  @useResult
  WidgetSelector<Radio<T>> withEnabled(bool enabled) {
    return withElementProp(prop: _enabled, match: equalsOrNull(enabled));
  }
}

/// Asserts the value and state of a [Radio].
extension RadioMatcher<T> on WidgetMatcher<Radio<T>> {
  /// Asserts that the radio stands for [value].
  WidgetMatcher<Radio<T>> hasValue(T value) {
    return hasWidgetProp(prop: _value<T>(), match: equalsOrNull(value));
  }

  /// Asserts that the value of the radio matches [match].
  WidgetMatcher<Radio<T>> hasValueWhere(MatchProp<T> match) {
    return hasWidgetProp(prop: _value<T>(), match: match);
  }

  /// The value the radio stands for, selected or not.
  T getValue() => getWidgetProp(_value<T>()) as T;

  /// Asserts that the radio is selected: its value equals the group value.
  ///
  /// ```dart
  /// spot<Radio<Fruit>>().withValue(Fruit.apple).existsOnce().isSelected();
  /// ```
  WidgetMatcher<Radio<T>> isSelected() {
    return hasElementProp(prop: _selected, match: (it) => it.isTrue());
  }

  /// Asserts that the radio is not selected.
  WidgetMatcher<Radio<T>> isNotSelected() {
    return hasElementProp(prop: _selected, match: (it) => it.isFalse());
  }

  /// Asserts that the radio reacts to taps.
  ///
  /// It does when [Radio.enabled] is `true`, or, when it is not set, when it
  /// has a [RadioGroup] ancestor or the deprecated `Radio.onChanged`.
  WidgetMatcher<Radio<T>> isEnabled() {
    return hasElementProp(prop: _enabled, match: (it) => it.isTrue());
  }

  /// Asserts that the radio ignores taps.
  WidgetMatcher<Radio<T>> isDisabled() {
    return hasElementProp(prop: _enabled, match: (it) => it.isFalse());
  }
}

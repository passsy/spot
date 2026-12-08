// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

/// The text of [widget] when it is a [Text], otherwise `null`.
///
/// Not exported, shared with `dropdown_menu.dart`.
String? textOf(Widget? widget) {
  return switch (widget) {
    Text(:final data?) => data,
    Text(:final textSpan?) => textSpan.toPlainText(),
    _ => null,
  };
}

// The props are functions, because a top-level field can't be generic over T.
NamedWidgetProp<DropdownButton<T>, T?> _value<T>() {
  return widgetProp('value', (widget) => widget.value);
}

// Same condition as _DropdownButtonState._enabled.
NamedWidgetProp<DropdownButton<T>, bool?> _enabled<T>() {
  return widgetProp('enabled', (widget) {
    final items = widget.items;
    return items != null && items.isNotEmpty && widget.onChanged != null;
  });
}

// A disabled button shows the disabledHint, falling back to the hint.
NamedWidgetProp<DropdownButton<T>, String?> _hintText<T>() {
  return widgetProp('hintText', (widget) {
    final enabled = _enabled<T>().get(widget)!;
    return textOf(enabled ? widget.hint : widget.disabledHint ?? widget.hint);
  });
}

/// Filters [DropdownButton]s by their selected value, state and hint.
///
/// Select them with their value type, e.g. `spot<DropdownButton<String>>()`.
/// A [DropdownButtonFormField] builds a [DropdownButton], so it is found too.
extension DropdownButtonSelector<T> on WidgetSelector<DropdownButton<T>> {
  /// Finds the dropdown buttons whose selected value is [value].
  ///
  /// ```dart
  /// spot<DropdownButton<String>>().withValue('Banana').existsOnce();
  /// ```
  @useResult
  WidgetSelector<DropdownButton<T>> withValue(T value) {
    return withWidgetProp(prop: _value<T>(), match: equalsOrNull(value));
  }

  /// Finds the dropdown buttons whose selected value matches [match].
  @useResult
  WidgetSelector<DropdownButton<T>> whereValue(MatchProp<T> match) {
    return withWidgetProp(prop: _value<T>(), match: match);
  }

  /// Finds the dropdown buttons that open on tap, or with `false` the
  /// disabled ones.
  ///
  /// A dropdown button is enabled when it has [DropdownButton.items] and a
  /// [DropdownButton.onChanged] callback.
  @useResult
  WidgetSelector<DropdownButton<T>> withEnabled(bool enabled) {
    return withWidgetProp(prop: _enabled<T>(), match: equalsOrNull(enabled));
  }

  /// Finds the dropdown buttons whose hint is the [Text] [hintText].
  ///
  /// A disabled button shows its [DropdownButton.disabledHint] instead, when
  /// it has one.
  ///
  /// ```dart
  /// spot<DropdownButton<String>>().withHintText('Pick a fruit').existsOnce();
  /// ```
  @useResult
  WidgetSelector<DropdownButton<T>> withHintText(String hintText) {
    return withWidgetProp(prop: _hintText<T>(), match: equalsOrNull(hintText));
  }

  /// Finds the dropdown buttons whose hint text matches [match].
  @useResult
  WidgetSelector<DropdownButton<T>> whereHintText(MatchProp<String> match) {
    return withWidgetProp(prop: _hintText<T>(), match: match);
  }
}

/// Asserts the selected value, state and hint of a [DropdownButton].
extension DropdownButtonMatcher<T> on WidgetMatcher<DropdownButton<T>> {
  /// Asserts that the selected value is [value], `null` for none.
  ///
  /// ```dart
  /// spot<DropdownButton<String>>().existsOnce().hasValue('Banana');
  /// ```
  WidgetMatcher<DropdownButton<T>> hasValue(T? value) {
    return hasWidgetProp(prop: _value<T>(), match: equalsOrNull(value));
  }

  /// Asserts that the selected value matches [match].
  WidgetMatcher<DropdownButton<T>> hasValueWhere(MatchProp<T> match) {
    return hasWidgetProp(prop: _value<T>(), match: match);
  }

  /// The selected value, `null` for none.
  T? getValue() => getWidgetProp(_value<T>());

  /// Asserts that the dropdown button opens on tap, because it has
  /// [DropdownButton.items] and a [DropdownButton.onChanged] callback.
  WidgetMatcher<DropdownButton<T>> isEnabled() {
    return hasWidgetProp(prop: _enabled<T>(), match: (it) => it.isTrue());
  }

  /// Asserts that the dropdown button ignores taps, because it has no
  /// [DropdownButton.items] or no [DropdownButton.onChanged] callback.
  WidgetMatcher<DropdownButton<T>> isDisabled() {
    return hasWidgetProp(prop: _enabled<T>(), match: (it) => it.isFalse());
  }

  /// Asserts that the hint is the [Text] [hintText], `null` for none.
  ///
  /// A disabled button shows its [DropdownButton.disabledHint] instead, when
  /// it has one. A hint that is no [Text] counts as `null`.
  WidgetMatcher<DropdownButton<T>> hasHintText(String? hintText) {
    return hasWidgetProp(prop: _hintText<T>(), match: equalsOrNull(hintText));
  }

  /// Asserts that the hint text matches [match].
  WidgetMatcher<DropdownButton<T>> hasHintTextWhere(MatchProp<String> match) {
    return hasWidgetProp(prop: _hintText<T>(), match: match);
  }

  /// The text of the hint the button shows without a value, `null` when it
  /// is no [Text].
  String? getHintText() => getWidgetProp(_hintText<T>());
}

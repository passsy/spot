// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

// Functions, not finals: the extensions need a NamedWidgetProp<W, T> for the
// concrete button type W, a NamedWidgetProp<ButtonStyleButton, T> is none.
NamedWidgetProp<W, bool?> _enabled<W extends ButtonStyleButton>() {
  return widgetProp('enabled', (widget) => widget.enabled);
}

NamedWidgetProp<W, ButtonStyle?> _style<W extends ButtonStyleButton>() {
  return widgetProp('style', (widget) => widget.style);
}

/// Filters [ElevatedButton]s, [FilledButton]s, [OutlinedButton]s and
/// [TextButton]s, all [ButtonStyleButton]s, by their state.
extension ButtonStyleButtonSelector<W extends ButtonStyleButton>
    on WidgetSelector<W> {
  /// Finds the buttons that are enabled, or disabled when [enabled] is false.
  ///
  /// A button is enabled when it has an `onPressed` or an `onLongPress`
  /// callback.
  ///
  /// ```dart
  /// spot<ElevatedButton>().withEnabled(true).existsOnce();
  /// ```
  @useResult
  WidgetSelector<W> withEnabled(bool enabled) {
    return withWidgetProp(prop: _enabled<W>(), match: equalsOrNull(enabled));
  }
}

/// Asserts the state and style of an [ElevatedButton],
/// [FilledButton], [OutlinedButton] or [TextButton].
extension ButtonStyleButtonMatcher<W extends ButtonStyleButton>
    on WidgetMatcher<W> {
  /// Asserts that the button has an `onPressed` or an `onLongPress` callback.
  ///
  /// ```dart
  /// spot<ElevatedButton>().withChild(spotText('Save')).existsOnce().isEnabled();
  /// ```
  WidgetMatcher<W> isEnabled() {
    return hasWidgetProp(prop: _enabled<W>(), match: (it) => it.isTrue());
  }

  /// Asserts that the button has neither an `onPressed` nor an `onLongPress`
  /// callback.
  WidgetMatcher<W> isDisabled() {
    return hasWidgetProp(prop: _enabled<W>(), match: (it) => it.isFalse());
  }

  /// Asserts the [ButtonStyle] set on the button, `null` for none.
  ///
  /// Only compares [ButtonStyleButton.style], not the style the button gets
  /// from its theme.
  ///
  /// ```dart
  /// spot<FilledButton>().existsOnce().hasStyle(dangerStyle);
  /// ```
  WidgetMatcher<W> hasStyle(ButtonStyle? style) {
    return hasWidgetProp(prop: _style<W>(), match: equalsOrNull(style));
  }

  /// Asserts that the [ButtonStyle] set on the button matches [match].
  ///
  /// Only checks [ButtonStyleButton.style], not the style from the theme.
  WidgetMatcher<W> hasStyleWhere(MatchProp<ButtonStyle> match) {
    return hasWidgetProp(prop: _style<W>(), match: match);
  }

  /// The [ButtonStyle] set on the button, not the one from its theme.
  ButtonStyle? getStyle() => getWidgetProp(_style<W>());
}

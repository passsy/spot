// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

// A function, because a top-level field can't be generic over T.
NamedWidgetProp<PopupMenuButton<T>, bool?> _enabled<T>() {
  return widgetProp('enabled', (widget) => widget.enabled);
}

// Like the button, falls back to the localized "Show menu".
final _tooltip = elementProp<String>('tooltip', (element) {
  final widget = element.widget as PopupMenuButton<Object?>;
  return widget.tooltip ?? MaterialLocalizations.of(element).showMenuTooltip;
});

/// Filters [PopupMenuButton]s by their state and tooltip.
///
/// Select them with their value type, e.g. `spot<PopupMenuButton<String>>()`.
extension PopupMenuButtonSelector<T> on WidgetSelector<PopupMenuButton<T>> {
  /// Finds the popup menu buttons that open their menu on tap, or with
  /// `false` the disabled ones.
  ///
  /// A popup menu button is enabled unless [PopupMenuButton.enabled] is
  /// `false`.
  @useResult
  WidgetSelector<PopupMenuButton<T>> withEnabled(bool enabled) {
    return withWidgetProp(prop: _enabled<T>(), match: equalsOrNull(enabled));
  }

  /// Finds the popup menu buttons with exactly the [tooltip].
  ///
  /// Without [PopupMenuButton.tooltip], the tooltip is the localized
  /// "Show menu".
  ///
  /// ```dart
  /// spot<PopupMenuButton<String>>().withTooltip('Sort').existsOnce();
  /// ```
  @useResult
  WidgetSelector<PopupMenuButton<T>> withTooltip(String tooltip) {
    return whereTooltip((it) => it.equals(tooltip));
  }

  /// Finds the popup menu buttons whose tooltip matches [match].
  @useResult
  WidgetSelector<PopupMenuButton<T>> whereTooltip(MatchProp<String> match) {
    return withElementProp(prop: _tooltip, match: match);
  }
}

/// Asserts the state and tooltip of a [PopupMenuButton].
extension PopupMenuButtonMatcher<T> on WidgetMatcher<PopupMenuButton<T>> {
  /// Asserts that the button opens its menu on tap, because
  /// [PopupMenuButton.enabled] is `true`.
  ///
  /// ```dart
  /// spot<PopupMenuButton<String>>().existsOnce().isEnabled();
  /// ```
  WidgetMatcher<PopupMenuButton<T>> isEnabled() {
    return hasWidgetProp(prop: _enabled<T>(), match: (it) => it.isTrue());
  }

  /// Asserts that the button ignores taps, because [PopupMenuButton.enabled]
  /// is `false`.
  WidgetMatcher<PopupMenuButton<T>> isDisabled() {
    return hasWidgetProp(prop: _enabled<T>(), match: (it) => it.isFalse());
  }

  /// Asserts that the button has exactly the [tooltip].
  ///
  /// Without [PopupMenuButton.tooltip], the tooltip is the localized
  /// "Show menu".
  WidgetMatcher<PopupMenuButton<T>> hasTooltip(String tooltip) {
    return hasElementProp(prop: _tooltip, match: (it) => it.equals(tooltip));
  }

  /// Asserts that the tooltip of the button matches [match].
  WidgetMatcher<PopupMenuButton<T>> hasTooltipWhere(MatchProp<String> match) {
    return hasElementProp(prop: _tooltip, match: match);
  }

  /// The tooltip of the button, the localized "Show menu" by default.
  String getTooltip() => getElementProp(_tooltip);
}

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

final _enabled = widgetProp<IconButton, bool?>(
  'enabled',
  (widget) => widget.onPressed != null,
);
final _tooltip = widgetProp<IconButton, String?>(
  'tooltip',
  (widget) => widget.tooltip,
);
final _icon = widgetProp<IconButton, IconData?>('icon', (widget) {
  final icon = widget.icon;
  return icon is Icon ? icon.icon : null;
});
final _selected = widgetProp<IconButton, bool?>(
  'isSelected',
  (widget) => widget.isSelected ?? false,
);

/// Filters [IconButton]s by their state, tooltip and icon.
extension IconButtonSelector on WidgetSelector<IconButton> {
  /// Finds the icon buttons that are enabled, or disabled when [enabled] is
  /// false.
  ///
  /// An [IconButton] is enabled when it has an [IconButton.onPressed]
  /// callback. An `onLongPress` alone does not enable it.
  ///
  /// ```dart
  /// spot<IconButton>().withEnabled(false).doesNotExist();
  /// ```
  @useResult
  WidgetSelector<IconButton> withEnabled(bool enabled) {
    return withWidgetProp(prop: _enabled, match: equalsOrNull(enabled));
  }

  /// Finds the icon buttons with exactly the [tooltip].
  ///
  /// ```dart
  /// spot<IconButton>().withTooltip('Delete').existsOnce();
  /// ```
  @useResult
  WidgetSelector<IconButton> withTooltip(String tooltip) {
    return withWidgetProp(prop: _tooltip, match: equalsOrNull(tooltip));
  }

  /// Finds the icon buttons whose tooltip matches [match].
  @useResult
  WidgetSelector<IconButton> whereTooltip(MatchProp<String> match) {
    return withWidgetProp(prop: _tooltip, match: match);
  }

  /// Finds the icon buttons that show [icon].
  ///
  /// Only matches when [IconButton.icon] is an [Icon]. The
  /// [IconButton.selectedIcon] is ignored.
  ///
  /// ```dart
  /// spot<IconButton>().withIcon(Icons.delete).existsOnce();
  /// ```
  @useResult
  WidgetSelector<IconButton> withIcon(IconData icon) {
    return withWidgetProp(prop: _icon, match: equalsOrNull(icon));
  }

  /// Finds the toggle icon buttons that are selected, or unselected when
  /// [selected] is false.
  ///
  /// Icon buttons without [IconButton.isSelected] are no toggle buttons and
  /// never match.
  @useResult
  WidgetSelector<IconButton> withSelected(bool selected) {
    return withWidgetProp(prop: _selected, match: equalsOrNull(selected));
  }
}

/// Asserts the state, tooltip and icon of an [IconButton].
extension IconButtonMatcher on WidgetMatcher<IconButton> {
  /// Asserts that the icon button has an [IconButton.onPressed] callback.
  ///
  /// ```dart
  /// spot<IconButton>().withTooltip('Delete').existsOnce().isEnabled();
  /// ```
  WidgetMatcher<IconButton> isEnabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isTrue());
  }

  /// Asserts that the icon button has no [IconButton.onPressed] callback.
  WidgetMatcher<IconButton> isDisabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isFalse());
  }

  /// Asserts that the icon button has exactly the [tooltip], `null` for
  /// none.
  WidgetMatcher<IconButton> hasTooltip(String? tooltip) {
    return hasWidgetProp(prop: _tooltip, match: equalsOrNull(tooltip));
  }

  /// Asserts that the tooltip of the icon button matches [match].
  WidgetMatcher<IconButton> hasTooltipWhere(MatchProp<String> match) {
    return hasWidgetProp(prop: _tooltip, match: match);
  }

  /// The tooltip of the icon button, `null` for none.
  String? getTooltip() => getWidgetProp(_tooltip);

  /// Asserts that the icon button shows [icon].
  ///
  /// `null` when [IconButton.icon] is no [Icon].
  ///
  /// ```dart
  /// spot<IconButton>().withTooltip('Delete').existsOnce().hasIcon(Icons.delete);
  /// ```
  WidgetMatcher<IconButton> hasIcon(IconData? icon) {
    return hasWidgetProp(prop: _icon, match: equalsOrNull(icon));
  }

  /// Asserts that the [IconData] of the icon button matches [match].
  WidgetMatcher<IconButton> hasIconWhere(MatchProp<IconData> match) {
    return hasWidgetProp(prop: _icon, match: match);
  }

  /// The [IconData] of [IconButton.icon], `null` when it is no [Icon].
  IconData? getIcon() => getWidgetProp(_icon);

  /// Asserts that the icon button is a toggle button that is selected.
  WidgetMatcher<IconButton> isSelected() {
    return hasWidgetProp(prop: _selected, match: (it) => it.isTrue());
  }

  /// Asserts that the icon button is not selected.
  ///
  /// An icon button without [IconButton.isSelected] is no toggle button and
  /// counts as not selected.
  WidgetMatcher<IconButton> isNotSelected() {
    return hasWidgetProp(prop: _selected, match: (it) => it.isFalse());
  }
}

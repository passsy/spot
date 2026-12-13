// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

final _enabled = widgetProp<MenuItemButton, bool?>(
  'enabled',
  (widget) => widget.enabled,
);
final _shortcut = widgetProp<MenuItemButton, MenuSerializableShortcut?>(
  'shortcut',
  (widget) => widget.shortcut,
);

/// Filters [MenuItemButton]s by their state and shortcut.
///
/// The entries of an open [DropdownMenu] are [MenuItemButton]s too.
extension MenuItemButtonSelector on WidgetSelector<MenuItemButton> {
  /// Finds the menu items that react to taps, or with `false` the disabled
  /// ones.
  ///
  /// A menu item is enabled when it has a [MenuItemButton.onPressed]
  /// callback.
  ///
  /// ```dart
  /// spot<MenuItemButton>().withEnabled(false).spotText('Paste').existsOnce();
  /// ```
  @useResult
  WidgetSelector<MenuItemButton> withEnabled(bool enabled) {
    return withWidgetProp(prop: _enabled, match: equalsOrNull(enabled));
  }

  /// Finds the menu items whose [MenuItemButton.shortcut] matches [match].
  ///
  /// Shortcuts have no value equality, so check their fields.
  ///
  /// ```dart
  /// spot<MenuItemButton>()
  ///     .whereShortcut(
  ///       (it) => it
  ///           .isA<SingleActivator>()
  ///           .has((it) => it.trigger, 'trigger')
  ///           .equals(LogicalKeyboardKey.keyS),
  ///     )
  ///     .existsOnce();
  /// ```
  @useResult
  WidgetSelector<MenuItemButton> whereShortcut(
    MatchProp<MenuSerializableShortcut> match,
  ) {
    return withWidgetProp(prop: _shortcut, match: match);
  }
}

/// Asserts the state and shortcut of a [MenuItemButton].
extension MenuItemButtonMatcher on WidgetMatcher<MenuItemButton> {
  /// Asserts that the menu item has a [MenuItemButton.onPressed] callback.
  WidgetMatcher<MenuItemButton> isEnabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isTrue());
  }

  /// Asserts that the menu item has no [MenuItemButton.onPressed] callback.
  WidgetMatcher<MenuItemButton> isDisabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isFalse());
  }

  /// Asserts that the [MenuItemButton.shortcut] matches [match].
  ///
  /// Shortcuts have no value equality, so check their fields as in
  /// [MenuItemButtonSelector.whereShortcut].
  WidgetMatcher<MenuItemButton> hasShortcutWhere(
    MatchProp<MenuSerializableShortcut> match,
  ) {
    return hasWidgetProp(prop: _shortcut, match: match);
  }

  /// The [MenuItemButton.shortcut], `null` for none.
  MenuSerializableShortcut? getShortcut() => getWidgetProp(_shortcut);
}

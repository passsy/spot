// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

final _enabled = widgetProp<ListTile, bool?>(
  'enabled',
  (widget) => widget.enabled,
);
final _selected = widgetProp<ListTile, bool?>(
  'selected',
  (widget) => widget.selected,
);
final _tappable = widgetProp<ListTile, bool?>('tappable', (widget) {
  return widget.enabled && (widget.onTap != null || widget.onLongPress != null);
});

/// Filters [ListTile]s by their state.
///
/// To find a tile by its text, select the text as a child. It matches text in
/// the title, subtitle, leading and trailing widgets alike:
///
/// ```dart
/// spot<ListTile>(children: [spotText('Settings')]).existsOnce();
/// ```
extension ListTileSelector on WidgetSelector<ListTile> {
  /// Finds the [ListTile]s that are enabled (`true`) or disabled (`false`).
  ///
  /// A disabled tile ignores taps and greys out its content.
  @useResult
  WidgetSelector<ListTile> withEnabled(bool enabled) {
    return withWidgetProp(prop: _enabled, match: equalsOrNull(enabled));
  }

  /// Finds the [ListTile]s that are selected (`true`) or not (`false`).
  ///
  /// ```dart
  /// spot<ListTile>().withSelected(true).spotText('Inbox').existsOnce();
  /// ```
  @useResult
  WidgetSelector<ListTile> withSelected(bool selected) {
    return withWidgetProp(prop: _selected, match: equalsOrNull(selected));
  }

  /// Finds the [ListTile]s that react to a tap or long press (`true`) or
  /// to neither (`false`).
  ///
  /// A tile is tappable when it is enabled and [ListTile.onTap] or
  /// [ListTile.onLongPress] is set.
  @useResult
  WidgetSelector<ListTile> withTappable(bool tappable) {
    return withWidgetProp(prop: _tappable, match: equalsOrNull(tappable));
  }
}

/// Asserts the state of a [ListTile].
extension ListTileMatcher on WidgetMatcher<ListTile> {
  /// Asserts that the tile is enabled.
  WidgetMatcher<ListTile> isEnabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isTrue());
  }

  /// Asserts that the tile is disabled: it ignores taps and greys out its
  /// content.
  WidgetMatcher<ListTile> isDisabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isFalse());
  }

  /// Asserts that the tile is selected.
  ///
  /// ```dart
  /// spot<ListTile>(children: [spotText('Inbox')]).existsOnce().isSelected();
  /// ```
  WidgetMatcher<ListTile> isSelected() {
    return hasWidgetProp(prop: _selected, match: (it) => it.isTrue());
  }

  /// Asserts that the tile is not selected.
  WidgetMatcher<ListTile> isNotSelected() {
    return hasWidgetProp(prop: _selected, match: (it) => it.isFalse());
  }

  /// Asserts that the tile reacts to a tap or long press: it is enabled and
  /// [ListTile.onTap] or [ListTile.onLongPress] is set.
  WidgetMatcher<ListTile> isTappable() {
    return hasWidgetProp(prop: _tappable, match: (it) => it.isTrue());
  }

  /// Asserts that the tile ignores taps, because it is disabled or neither
  /// [ListTile.onTap] nor [ListTile.onLongPress] is set.
  WidgetMatcher<ListTile> isNotTappable() {
    return hasWidgetProp(prop: _tappable, match: (it) => it.isFalse());
  }
}

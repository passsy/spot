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
final _dense = widgetProp<ListTile, bool?>('dense', (widget) => widget.dense);
final _isThreeLine = widgetProp<ListTile, bool?>(
  'isThreeLine',
  (widget) => widget.isThreeLine,
);
final _tappable = widgetProp<ListTile, bool?>(
  'tappable',
  (widget) => widget.onTap != null || widget.onLongPress != null,
);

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
    return whereProp(_enabled, equalsOrNull(enabled));
  }

  /// Finds the [ListTile]s that are selected (`true`) or not (`false`).
  ///
  /// ```dart
  /// spot<ListTile>().withSelected(true).spotText('Inbox').existsOnce();
  /// ```
  @useResult
  WidgetSelector<ListTile> withSelected(bool selected) {
    return whereProp(_selected, equalsOrNull(selected));
  }

  /// Finds the [ListTile]s whose [ListTile.dense] is set to [dense].
  ///
  /// Only matches what is set on the widget, `null` leaves it to the
  /// `ListTileTheme`.
  @useResult
  WidgetSelector<ListTile> withDense(bool? dense) {
    return whereProp(_dense, equalsOrNull(dense));
  }

  /// Finds the [ListTile]s whose [ListTile.isThreeLine] is set to
  /// [isThreeLine].
  ///
  /// Only matches what is set on the widget, `null` leaves it to the
  /// `ListTileTheme`.
  @useResult
  WidgetSelector<ListTile> withIsThreeLine(bool? isThreeLine) {
    return whereProp(_isThreeLine, equalsOrNull(isThreeLine));
  }

  /// Finds the [ListTile]s that react to a tap or long press (`true`) or
  /// to neither (`false`).
  ///
  /// A tile is tappable when [ListTile.onTap] or [ListTile.onLongPress] is
  /// set, whether or not it is enabled.
  @useResult
  WidgetSelector<ListTile> withTappable(bool tappable) {
    return whereProp(_tappable, equalsOrNull(tappable));
  }
}

/// Asserts the state of a [ListTile].
extension ListTileMatcher on WidgetMatcher<ListTile> {
  /// Asserts that the tile is enabled.
  WidgetMatcher<ListTile> isEnabled() {
    return hasWidgetProp(prop: _enabled, match: equalsOrNull(true));
  }

  /// Asserts that the tile is disabled: it ignores taps and greys out its
  /// content.
  WidgetMatcher<ListTile> isDisabled() {
    return hasWidgetProp(prop: _enabled, match: equalsOrNull(false));
  }

  /// Asserts that the tile is selected.
  ///
  /// ```dart
  /// spot<ListTile>(children: [spotText('Inbox')]).existsOnce().isSelected();
  /// ```
  WidgetMatcher<ListTile> isSelected() {
    return hasWidgetProp(prop: _selected, match: equalsOrNull(true));
  }

  /// Asserts that the tile is not selected.
  WidgetMatcher<ListTile> isNotSelected() {
    return hasWidgetProp(prop: _selected, match: equalsOrNull(false));
  }

  /// Asserts what [ListTile.dense] is set to.
  ///
  /// Only checks what is set on the widget, `null` leaves it to the
  /// `ListTileTheme`.
  WidgetMatcher<ListTile> hasDense(bool? dense) {
    return hasWidgetProp(prop: _dense, match: equalsOrNull(dense));
  }

  /// Asserts what [ListTile.isThreeLine] is set to.
  ///
  /// Only checks what is set on the widget, `null` leaves it to the
  /// `ListTileTheme`.
  WidgetMatcher<ListTile> hasIsThreeLine(bool? isThreeLine) {
    return hasWidgetProp(prop: _isThreeLine, match: equalsOrNull(isThreeLine));
  }

  /// Asserts that the tile reacts to a tap or long press, because
  /// [ListTile.onTap] or [ListTile.onLongPress] is set.
  ///
  /// Does not check [isEnabled], a disabled tile ignores taps either way.
  WidgetMatcher<ListTile> isTappable() {
    return hasWidgetProp(prop: _tappable, match: equalsOrNull(true));
  }

  /// Asserts that neither [ListTile.onTap] nor [ListTile.onLongPress] is set.
  WidgetMatcher<ListTile> isNotTappable() {
    return hasWidgetProp(prop: _tappable, match: equalsOrNull(false));
  }
}

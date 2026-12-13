// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

// Reads the controller of the Expansible the tile builds, because without
// ExpansionTile.controller the state lives in a controller private to the
// tile. The first Expansible below the tile is its own, nested tiles come
// later.
final _expanded = elementProp<bool>('expanded', (element) {
  Expansible? found;
  void visit(Element child) {
    if (found != null) {
      return;
    }
    final widget = child.widget;
    if (widget is Expansible) {
      found = widget;
      return;
    }
    child.visitChildren(visit);
  }

  element.visitChildren(visit);
  if (found == null) {
    throw StateError('No Expansible below ${element.widget}');
  }
  return found!.controller.isExpanded;
});
final _enabled = widgetProp<ExpansionTile, bool?>(
  'enabled',
  (widget) => widget.enabled,
);

/// Filters [ExpansionTile]s by whether they are expanded and enabled.
///
/// To find a tile by its text, select the text as a child. It matches the
/// title, subtitle and, while expanded, the children alike:
///
/// ```dart
/// spot<ExpansionTile>(children: [spotText('Advanced')]).existsOnce();
/// ```
extension ExpansionTileSelector on WidgetSelector<ExpansionTile> {
  /// Finds the [ExpansionTile]s that are currently expanded (`true`) or
  /// collapsed (`false`).
  ///
  /// Reflects taps and [ExpansibleController] calls, not only
  /// [ExpansionTile.initiallyExpanded].
  ///
  /// ```dart
  /// spot<ExpansionTile>().withExpanded(true).existsOnce();
  /// ```
  @useResult
  WidgetSelector<ExpansionTile> withExpanded(bool expanded) {
    return withElementProp(prop: _expanded, match: equalsOrNull(expanded));
  }

  /// Finds the [ExpansionTile]s that react to taps (`true`) or not
  /// (`false`).
  @useResult
  WidgetSelector<ExpansionTile> withEnabled(bool enabled) {
    return withWidgetProp(prop: _enabled, match: equalsOrNull(enabled));
  }
}

/// Asserts the state of an [ExpansionTile].
extension ExpansionTileMatcher on WidgetMatcher<ExpansionTile> {
  /// Asserts that the tile is currently expanded and shows its children.
  ///
  /// Reflects taps and [ExpansibleController] calls, not only
  /// [ExpansionTile.initiallyExpanded].
  ///
  /// ```dart
  /// final tile = spot<ExpansionTile>(children: [spotText('Advanced')]);
  /// await act.tap(tile);
  /// await tester.pumpAndSettle();
  /// tile.existsOnce().isExpanded();
  /// ```
  WidgetMatcher<ExpansionTile> isExpanded() {
    return hasElementProp(prop: _expanded, match: (it) => it.isTrue());
  }

  /// Asserts that the tile is currently collapsed.
  WidgetMatcher<ExpansionTile> isCollapsed() {
    return hasElementProp(prop: _expanded, match: (it) => it.isFalse());
  }

  /// Asserts that the tile expands and collapses on tap.
  WidgetMatcher<ExpansionTile> isEnabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isTrue());
  }

  /// Asserts that the tile ignores taps, because [ExpansionTile.enabled] is
  /// `false`.
  WidgetMatcher<ExpansionTile> isDisabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isFalse());
  }
}

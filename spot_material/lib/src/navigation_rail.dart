// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

final _selectedIndex = widgetProp<NavigationRail, int?>(
  'selectedIndex',
  (widget) => widget.selectedIndex,
);
final _selectedLabel = widgetProp<NavigationRail, String?>('selectedLabel', (
  widget,
) {
  final index = widget.selectedIndex;
  if (index == null || index < 0 || index >= widget.destinations.length) {
    return null;
  }
  return textOfLabel(widget.destinations[index].label);
});
final _destinationCount = widgetProp<NavigationRail, int?>(
  'destinationCount',
  (widget) => widget.destinations.length,
);

/// The text of a destination [label] when it is a [Text], otherwise `null`.
///
/// Not exported, shared with `navigation_drawer.dart`.
String? textOfLabel(Widget label) {
  if (label is! Text) {
    return null;
  }
  return label.data ?? label.textSpan?.toPlainText();
}

/// Filters [NavigationRail]s by their selected destination.
extension NavigationRailSelector on WidgetSelector<NavigationRail> {
  /// Finds the [NavigationRail]s whose [NavigationRail.selectedIndex] is
  /// [index].
  ///
  /// ```dart
  /// spot<NavigationRail>().withSelectedIndex(1).existsOnce();
  /// ```
  @useResult
  WidgetSelector<NavigationRail> withSelectedIndex(int index) {
    return withWidgetProp(prop: _selectedIndex, match: equalsOrNull(index));
  }

  /// Finds the [NavigationRail]s whose selected destination is labeled
  /// [label].
  ///
  /// Only reads a [NavigationRailDestination.label] that is a [Text].
  ///
  /// ```dart
  /// spot<NavigationRail>().withSelectedLabel('Inbox').existsOnce();
  /// ```
  @useResult
  WidgetSelector<NavigationRail> withSelectedLabel(String label) {
    return withWidgetProp(prop: _selectedLabel, match: equalsOrNull(label));
  }

  /// Finds the [NavigationRail]s whose selected destination label matches
  /// [match].
  @useResult
  WidgetSelector<NavigationRail> whereSelectedLabel(MatchProp<String> match) {
    return withWidgetProp(prop: _selectedLabel, match: match);
  }
}

/// Asserts which destination of a [NavigationRail] is selected.
extension NavigationRailMatcher on WidgetMatcher<NavigationRail> {
  /// Asserts that the destination at [index] is selected, or none when
  /// `null`.
  ///
  /// ```dart
  /// spot<NavigationRail>().existsOnce().hasSelectedIndex(1);
  /// ```
  WidgetMatcher<NavigationRail> hasSelectedIndex(int? index) {
    return hasWidgetProp(prop: _selectedIndex, match: equalsOrNull(index));
  }

  /// The [NavigationRail.selectedIndex], `null` when no destination is
  /// selected.
  int? getSelectedIndex() => getWidgetProp(_selectedIndex);

  /// Asserts that the selected destination is labeled [label].
  ///
  /// Only reads a [NavigationRailDestination.label] that is a [Text]. Any
  /// other label widget, or no selection, counts as `null`.
  ///
  /// ```dart
  /// spot<NavigationRail>().existsOnce().hasSelectedLabel('Inbox');
  /// ```
  WidgetMatcher<NavigationRail> hasSelectedLabel(String? label) {
    return hasWidgetProp(prop: _selectedLabel, match: equalsOrNull(label));
  }

  /// Asserts that the label of the selected destination matches [match].
  WidgetMatcher<NavigationRail> hasSelectedLabelWhere(MatchProp<String> match) {
    return hasWidgetProp(prop: _selectedLabel, match: match);
  }

  /// The text of the selected destination label, see [hasSelectedLabel].
  String? getSelectedLabel() => getWidgetProp(_selectedLabel);

  /// Asserts the number of [NavigationRail.destinations].
  WidgetMatcher<NavigationRail> hasDestinationCount(int count) {
    return hasWidgetProp(prop: _destinationCount, match: equalsOrNull(count));
  }
}

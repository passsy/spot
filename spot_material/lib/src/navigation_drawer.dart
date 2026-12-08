// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/navigation_rail.dart';
import 'package:spot_material/src/props.dart';

// Like NavigationDrawer itself, counts only the NavigationDrawerDestination
// children, not headers or dividers.
List<NavigationDrawerDestination> _destinations(NavigationDrawer widget) {
  return widget.children.whereType<NavigationDrawerDestination>().toList();
}

final _selectedIndex = widgetProp<NavigationDrawer, int?>(
  'selectedIndex',
  (widget) => widget.selectedIndex,
);
final _selectedLabel = widgetProp<NavigationDrawer, String?>('selectedLabel', (
  widget,
) {
  final index = widget.selectedIndex;
  final destinations = _destinations(widget);
  if (index == null || index < 0 || index >= destinations.length) {
    return null;
  }
  return textOfLabel(destinations[index].label);
});
final _destinationCount = widgetProp<NavigationDrawer, int?>(
  'destinationCount',
  (widget) => _destinations(widget).length,
);

/// Filters [NavigationDrawer]s by their selected destination.
extension NavigationDrawerSelector on WidgetSelector<NavigationDrawer> {
  /// Finds the [NavigationDrawer]s whose [NavigationDrawer.selectedIndex] is
  /// [index].
  ///
  /// The index counts only the [NavigationDrawerDestination] children.
  ///
  /// ```dart
  /// spot<NavigationDrawer>().withSelectedIndex(1).existsOnce();
  /// ```
  @useResult
  WidgetSelector<NavigationDrawer> withSelectedIndex(int index) {
    return withWidgetProp(prop: _selectedIndex, match: equalsOrNull(index));
  }

  /// Finds the [NavigationDrawer]s whose selected destination is labeled
  /// [label].
  ///
  /// Only reads a [NavigationDrawerDestination.label] that is a [Text].
  ///
  /// ```dart
  /// spot<NavigationDrawer>().withSelectedLabel('Inbox').existsOnce();
  /// ```
  @useResult
  WidgetSelector<NavigationDrawer> withSelectedLabel(String label) {
    return withWidgetProp(prop: _selectedLabel, match: equalsOrNull(label));
  }

  /// Finds the [NavigationDrawer]s whose selected destination label matches
  /// [match].
  @useResult
  WidgetSelector<NavigationDrawer> whereSelectedLabel(MatchProp<String> match) {
    return withWidgetProp(prop: _selectedLabel, match: match);
  }
}

/// Asserts which destination of a [NavigationDrawer] is selected.
extension NavigationDrawerMatcher on WidgetMatcher<NavigationDrawer> {
  /// Asserts that the destination at [index] is selected, or none when
  /// `null`.
  ///
  /// The index counts only the [NavigationDrawerDestination] children.
  ///
  /// ```dart
  /// spot<NavigationDrawer>().existsOnce().hasSelectedIndex(1);
  /// ```
  WidgetMatcher<NavigationDrawer> hasSelectedIndex(int? index) {
    return hasWidgetProp(prop: _selectedIndex, match: equalsOrNull(index));
  }

  /// The [NavigationDrawer.selectedIndex], `null` when no destination is
  /// selected.
  int? getSelectedIndex() => getWidgetProp(_selectedIndex);

  /// Asserts that the selected destination is labeled [label].
  ///
  /// Only reads a [NavigationDrawerDestination.label] that is a [Text]. Any
  /// other label widget, or no selection, counts as `null`.
  ///
  /// ```dart
  /// spot<NavigationDrawer>().existsOnce().hasSelectedLabel('Inbox');
  /// ```
  WidgetMatcher<NavigationDrawer> hasSelectedLabel(String? label) {
    return hasWidgetProp(prop: _selectedLabel, match: equalsOrNull(label));
  }

  /// Asserts that the label of the selected destination matches [match].
  WidgetMatcher<NavigationDrawer> hasSelectedLabelWhere(
    MatchProp<String> match,
  ) {
    return hasWidgetProp(prop: _selectedLabel, match: match);
  }

  /// The text of the selected destination label, see [hasSelectedLabel].
  String? getSelectedLabel() => getWidgetProp(_selectedLabel);

  /// Asserts the number of [NavigationDrawerDestination] children.
  WidgetMatcher<NavigationDrawer> hasDestinationCount(int count) {
    return hasWidgetProp(prop: _destinationCount, match: equalsOrNull(count));
  }
}

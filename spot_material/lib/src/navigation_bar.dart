// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

final _selectedIndex = widgetProp<NavigationBar, int?>(
  'selectedIndex',
  (widget) => widget.selectedIndex,
);
final _selectedLabel = widgetProp<NavigationBar, String?>('selectedLabel', (
  widget,
) {
  final index = widget.selectedIndex;
  if (index < 0 || index >= widget.destinations.length) {
    return null;
  }
  final destination = widget.destinations[index];
  return destination is NavigationDestination ? destination.label : null;
});
final _destinationCount = widgetProp<NavigationBar, int?>(
  'destinationCount',
  (widget) => widget.destinations.length,
);

/// Filters [NavigationBar]s by their selected destination.
extension NavigationBarSelector on WidgetSelector<NavigationBar> {
  /// Finds the [NavigationBar]s whose [NavigationBar.selectedIndex] is
  /// [index].
  ///
  /// ```dart
  /// spot<NavigationBar>().withSelectedIndex(1).existsOnce();
  /// ```
  @useResult
  WidgetSelector<NavigationBar> withSelectedIndex(int index) {
    return withWidgetProp(prop: _selectedIndex, match: equalsOrNull(index));
  }

  /// Finds the [NavigationBar]s whose selected [NavigationDestination] is
  /// labeled [label].
  ///
  /// ```dart
  /// spot<NavigationBar>().withSelectedLabel('Inbox').existsOnce();
  /// ```
  @useResult
  WidgetSelector<NavigationBar> withSelectedLabel(String label) {
    return withWidgetProp(prop: _selectedLabel, match: equalsOrNull(label));
  }

  /// Finds the [NavigationBar]s whose selected destination label matches
  /// [match].
  @useResult
  WidgetSelector<NavigationBar> whereSelectedLabel(MatchProp<String> match) {
    return withWidgetProp(prop: _selectedLabel, match: match);
  }
}

/// Asserts which destination of a [NavigationBar] is selected.
extension NavigationBarMatcher on WidgetMatcher<NavigationBar> {
  /// Asserts that the destination at [index] is selected.
  ///
  /// ```dart
  /// spot<NavigationBar>().existsOnce().hasSelectedIndex(1);
  /// ```
  WidgetMatcher<NavigationBar> hasSelectedIndex(int index) {
    return hasWidgetProp(prop: _selectedIndex, match: equalsOrNull(index));
  }

  /// The [NavigationBar.selectedIndex].
  int getSelectedIndex() => getWidgetProp(_selectedIndex)!;

  /// Asserts that the selected destination is labeled [label].
  ///
  /// Reads [NavigationDestination.label]. A destination of another widget
  /// type counts as `null`.
  ///
  /// ```dart
  /// spot<NavigationBar>().existsOnce().hasSelectedLabel('Inbox');
  /// ```
  WidgetMatcher<NavigationBar> hasSelectedLabel(String? label) {
    return hasWidgetProp(prop: _selectedLabel, match: equalsOrNull(label));
  }

  /// Asserts that the label of the selected destination matches [match].
  WidgetMatcher<NavigationBar> hasSelectedLabelWhere(MatchProp<String> match) {
    return hasWidgetProp(prop: _selectedLabel, match: match);
  }

  /// The [NavigationDestination.label] of the selected destination.
  String? getSelectedLabel() => getWidgetProp(_selectedLabel);

  /// Asserts the number of [NavigationBar.destinations].
  WidgetMatcher<NavigationBar> hasDestinationCount(int count) {
    return hasWidgetProp(prop: _destinationCount, match: equalsOrNull(count));
  }
}

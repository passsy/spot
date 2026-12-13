// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

final _selectedIndex = widgetProp<BottomNavigationBar, int?>(
  'currentIndex',
  (widget) => widget.currentIndex,
);
final _selectedLabel = widgetProp<BottomNavigationBar, String?>(
  'selectedLabel',
  (widget) => widget.items[widget.currentIndex].label,
);
final _itemCount = widgetProp<BottomNavigationBar, int?>(
  'itemCount',
  (widget) => widget.items.length,
);

/// Filters [BottomNavigationBar]s by their selected item.
extension BottomNavigationBarSelector on WidgetSelector<BottomNavigationBar> {
  /// Finds the [BottomNavigationBar]s whose
  /// [BottomNavigationBar.currentIndex] is [index].
  ///
  /// ```dart
  /// spot<BottomNavigationBar>().withSelectedIndex(1).existsOnce();
  /// ```
  @useResult
  WidgetSelector<BottomNavigationBar> withSelectedIndex(int index) {
    return withWidgetProp(prop: _selectedIndex, match: equalsOrNull(index));
  }

  /// Finds the [BottomNavigationBar]s whose selected item has the
  /// [BottomNavigationBarItem.label] [label].
  ///
  /// ```dart
  /// spot<BottomNavigationBar>().withSelectedLabel('Inbox').existsOnce();
  /// ```
  @useResult
  WidgetSelector<BottomNavigationBar> withSelectedLabel(String label) {
    return withWidgetProp(prop: _selectedLabel, match: equalsOrNull(label));
  }

  /// Finds the [BottomNavigationBar]s whose selected item label matches
  /// [match].
  @useResult
  WidgetSelector<BottomNavigationBar> whereSelectedLabel(
    MatchProp<String> match,
  ) {
    return withWidgetProp(prop: _selectedLabel, match: match);
  }
}

/// Asserts which item of a [BottomNavigationBar] is selected.
extension BottomNavigationBarMatcher on WidgetMatcher<BottomNavigationBar> {
  /// Asserts that the item at [index] is selected, the
  /// [BottomNavigationBar.currentIndex].
  ///
  /// ```dart
  /// spot<BottomNavigationBar>().existsOnce().hasSelectedIndex(1);
  /// ```
  WidgetMatcher<BottomNavigationBar> hasSelectedIndex(int index) {
    return hasWidgetProp(prop: _selectedIndex, match: equalsOrNull(index));
  }

  /// The [BottomNavigationBar.currentIndex].
  int getSelectedIndex() => getWidgetProp(_selectedIndex)!;

  /// Asserts that the selected item is labeled [label], or has no label when
  /// `null`.
  ///
  /// ```dart
  /// spot<BottomNavigationBar>().existsOnce().hasSelectedLabel('Inbox');
  /// ```
  WidgetMatcher<BottomNavigationBar> hasSelectedLabel(String? label) {
    return hasWidgetProp(prop: _selectedLabel, match: equalsOrNull(label));
  }

  /// Asserts that the label of the selected item matches [match].
  WidgetMatcher<BottomNavigationBar> hasSelectedLabelWhere(
    MatchProp<String> match,
  ) {
    return hasWidgetProp(prop: _selectedLabel, match: match);
  }

  /// The [BottomNavigationBarItem.label] of the selected item.
  String? getSelectedLabel() => getWidgetProp(_selectedLabel);

  /// Asserts the number of [BottomNavigationBar.items].
  WidgetMatcher<BottomNavigationBar> hasItemCount(int count) {
    return hasWidgetProp(prop: _itemCount, match: equalsOrNull(count));
  }
}

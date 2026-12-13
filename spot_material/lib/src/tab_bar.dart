// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

// Resolves the controller like TabBar does, so the index follows taps also
// when the tabs come from a DefaultTabController.
TabController? _controller(Element element) {
  final widget = element.widget as TabBar;
  return widget.controller ?? DefaultTabController.maybeOf(element);
}

final _selectedIndex = elementProp<int?>(
  'selectedIndex',
  (element) => _controller(element)?.index,
);
final _selectedLabel = elementProp<String?>('selectedLabel', (element) {
  final index = _controller(element)?.index;
  final tabs = (element.widget as TabBar).tabs;
  if (index == null || index >= tabs.length) {
    return null;
  }
  final tab = tabs[index];
  return tab is Tab ? tab.text : null;
});
final _tabCount = widgetProp<TabBar, int?>(
  'tabCount',
  (widget) => widget.tabs.length,
);

/// Filters [TabBar]s by their selected tab.
///
/// The selected tab is the index of the [TabBar.controller], or of the
/// enclosing [DefaultTabController] when it is null.
extension TabBarSelector on WidgetSelector<TabBar> {
  /// Finds the [TabBar]s whose selected tab is at [index].
  ///
  /// ```dart
  /// spot<TabBar>().withSelectedIndex(1).existsOnce();
  /// ```
  @useResult
  WidgetSelector<TabBar> withSelectedIndex(int index) {
    return withElementProp(prop: _selectedIndex, match: equalsOrNull(index));
  }

  /// Finds the [TabBar]s whose selected [Tab] has the [Tab.text] [label].
  ///
  /// ```dart
  /// spot<TabBar>().withSelectedLabel('Settings').existsOnce();
  /// ```
  @useResult
  WidgetSelector<TabBar> withSelectedLabel(String label) {
    return withElementProp(prop: _selectedLabel, match: equalsOrNull(label));
  }

  /// Finds the [TabBar]s whose selected tab text matches [match].
  @useResult
  WidgetSelector<TabBar> whereSelectedLabel(MatchProp<String> match) {
    return withElementProp(prop: _selectedLabel, match: match);
  }
}

/// Asserts which tab of a [TabBar] is selected.
///
/// The selected tab is the index of the [TabBar.controller], or of the
/// enclosing [DefaultTabController] when it is null.
extension TabBarMatcher on WidgetMatcher<TabBar> {
  /// Asserts that the tab at [index] is selected.
  ///
  /// ```dart
  /// await act.tap(spotText('Settings'));
  /// spot<TabBar>().existsOnce().hasSelectedIndex(1);
  /// ```
  WidgetMatcher<TabBar> hasSelectedIndex(int index) {
    return hasElementProp(prop: _selectedIndex, match: equalsOrNull(index));
  }

  /// The index of the selected tab.
  int getSelectedIndex() => getElementProp(_selectedIndex)!;

  /// Asserts that the selected tab shows [label].
  ///
  /// Only reads the [Tab.text] of a [Tab]. A [Tab.child] or a tab of another
  /// widget type counts as `null`.
  ///
  /// ```dart
  /// spot<TabBar>().existsOnce().hasSelectedLabel('Settings');
  /// ```
  WidgetMatcher<TabBar> hasSelectedLabel(String? label) {
    return hasElementProp(prop: _selectedLabel, match: equalsOrNull(label));
  }

  /// Asserts that the text of the selected tab matches [match].
  WidgetMatcher<TabBar> hasSelectedLabelWhere(MatchProp<String> match) {
    return hasElementProp(prop: _selectedLabel, match: match);
  }

  /// The [Tab.text] of the selected tab, see [hasSelectedLabel].
  String? getSelectedLabel() => getElementProp(_selectedLabel);

  /// Asserts the number of [TabBar.tabs].
  WidgetMatcher<TabBar> hasTabCount(int count) {
    return hasWidgetProp(prop: _tabCount, match: equalsOrNull(count));
  }
}

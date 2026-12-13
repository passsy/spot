// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';
import 'package:spot_material/src/widget_text.dart';

final _visible = widgetProp<Badge, bool?>(
  'visible',
  (widget) => widget.isLabelVisible,
);
final _labelText = widgetProp<Badge, String?>(
  'labelText',
  (widget) => plainTextOf(widget.label),
);

/// Filters [Badge]s by whether they show and what their label says.
extension BadgeSelector on WidgetSelector<Badge> {
  /// Finds the [Badge]s that are shown (`true`) or hidden (`false`).
  ///
  /// A hidden badge has [Badge.isLabelVisible] set to `false` and only shows
  /// its child.
  @useResult
  WidgetSelector<Badge> withVisible(bool visible) {
    return withWidgetProp(prop: _visible, match: equalsOrNull(visible));
  }

  /// Finds the [Badge]s whose label is a [Text] showing exactly [labelText].
  ///
  /// A [Badge.count] label is its count, or `'999+'` above 999 by default.
  ///
  /// ```dart
  /// spot<Badge>().withLabelText('3').existsOnce();
  /// ```
  @useResult
  WidgetSelector<Badge> withLabelText(String labelText) {
    return withWidgetProp(prop: _labelText, match: equalsOrNull(labelText));
  }

  /// Finds the [Badge]s whose [Text] label matches [match].
  @useResult
  WidgetSelector<Badge> whereLabelText(MatchProp<String> match) {
    return withWidgetProp(prop: _labelText, match: match);
  }
}

/// Asserts whether a [Badge] shows and what its label says.
extension BadgeMatcher on WidgetMatcher<Badge> {
  /// Asserts that the badge is shown, because [Badge.isLabelVisible] is
  /// `true`.
  ///
  /// ```dart
  /// spot<Badge>().existsOnce().isVisible().hasLabelText('3');
  /// ```
  WidgetMatcher<Badge> isVisible() {
    return hasWidgetProp(prop: _visible, match: (it) => it.isTrue());
  }

  /// Asserts that the badge is hidden, because [Badge.isLabelVisible] is
  /// `false`. Only its child shows.
  WidgetMatcher<Badge> isHidden() {
    return hasWidgetProp(prop: _visible, match: (it) => it.isFalse());
  }

  /// Asserts that the label is a [Text] showing exactly [labelText].
  ///
  /// A [Badge.count] label is its count, or `'999+'` above 999 by default.
  /// A small badge without a label, or a label that is not a [Text], counts
  /// as `null`.
  WidgetMatcher<Badge> hasLabelText(String? labelText) {
    return hasWidgetProp(prop: _labelText, match: equalsOrNull(labelText));
  }

  /// Asserts that the [Text] label matches [match].
  WidgetMatcher<Badge> hasLabelTextWhere(MatchProp<String> match) {
    return hasWidgetProp(prop: _labelText, match: match);
  }

  /// The text of the [Text] label, `null` without one.
  String? getLabelText() => getWidgetProp(_labelText);
}

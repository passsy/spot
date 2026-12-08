// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

final _enabled = widgetProp<FloatingActionButton, bool?>(
  'enabled',
  (widget) => widget.onPressed != null,
);
final _tooltip = widgetProp<FloatingActionButton, String?>(
  'tooltip',
  (widget) => widget.tooltip,
);
final _extended = widgetProp<FloatingActionButton, bool?>(
  'isExtended',
  (widget) => widget.isExtended,
);

/// Filters [FloatingActionButton]s by their state, tooltip and whether they
/// are extended.
extension FloatingActionButtonSelector on WidgetSelector<FloatingActionButton> {
  /// Finds the floating action buttons that are enabled, or disabled when
  /// [enabled] is false.
  ///
  /// A [FloatingActionButton] is enabled when it has an
  /// [FloatingActionButton.onPressed] callback.
  ///
  /// ```dart
  /// spot<FloatingActionButton>().withEnabled(true).existsOnce();
  /// ```
  @useResult
  WidgetSelector<FloatingActionButton> withEnabled(bool enabled) {
    return withWidgetProp(prop: _enabled, match: equalsOrNull(enabled));
  }

  /// Finds the floating action buttons with exactly the [tooltip].
  ///
  /// ```dart
  /// spot<FloatingActionButton>().withTooltip('Increment').existsOnce();
  /// ```
  @useResult
  WidgetSelector<FloatingActionButton> withTooltip(String tooltip) {
    return withWidgetProp(prop: _tooltip, match: equalsOrNull(tooltip));
  }

  /// Finds the floating action buttons whose tooltip matches [match].
  @useResult
  WidgetSelector<FloatingActionButton> whereTooltip(MatchProp<String> match) {
    return withWidgetProp(prop: _tooltip, match: match);
  }

  /// Finds the floating action buttons that show their label, or only their
  /// icon when [extended] is false.
  ///
  /// See [FloatingActionButton.isExtended].
  ///
  /// ```dart
  /// spot<FloatingActionButton>().withExtended(true).existsOnce();
  /// ```
  @useResult
  WidgetSelector<FloatingActionButton> withExtended(bool extended) {
    return withWidgetProp(prop: _extended, match: equalsOrNull(extended));
  }
}

/// Asserts the state, tooltip and whether a [FloatingActionButton] is
/// extended.
extension FloatingActionButtonMatcher on WidgetMatcher<FloatingActionButton> {
  /// Asserts that the floating action button has an
  /// [FloatingActionButton.onPressed] callback.
  ///
  /// ```dart
  /// spot<FloatingActionButton>().existsOnce().isEnabled();
  /// ```
  WidgetMatcher<FloatingActionButton> isEnabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isTrue());
  }

  /// Asserts that the floating action button has no
  /// [FloatingActionButton.onPressed] callback.
  WidgetMatcher<FloatingActionButton> isDisabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isFalse());
  }

  /// Asserts that the floating action button has exactly the [tooltip],
  /// `null` for none.
  WidgetMatcher<FloatingActionButton> hasTooltip(String? tooltip) {
    return hasWidgetProp(prop: _tooltip, match: equalsOrNull(tooltip));
  }

  /// Asserts that the tooltip of the floating action button matches [match].
  WidgetMatcher<FloatingActionButton> hasTooltipWhere(MatchProp<String> match) {
    return hasWidgetProp(prop: _tooltip, match: match);
  }

  /// The tooltip of the floating action button, `null` for none.
  String? getTooltip() => getWidgetProp(_tooltip);

  /// Asserts that the floating action button shows its label next to its
  /// icon, see [FloatingActionButton.isExtended].
  WidgetMatcher<FloatingActionButton> isExtended() {
    return hasWidgetProp(prop: _extended, match: (it) => it.isTrue());
  }

  /// Asserts that the floating action button shows only its icon.
  WidgetMatcher<FloatingActionButton> isNotExtended() {
    return hasWidgetProp(prop: _extended, match: (it) => it.isFalse());
  }
}

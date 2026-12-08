// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

final _message = widgetProp<Tooltip, String?>('message', (widget) {
  return widget.message ?? widget.richMessage?.toPlainText();
});
final _triggerMode = widgetProp<Tooltip, TooltipTriggerMode?>(
  'triggerMode',
  (widget) => widget.triggerMode,
);
final _waitDuration = widgetProp<Tooltip, Duration?>(
  'waitDuration',
  (widget) => widget.waitDuration,
);
final _showDuration = widgetProp<Tooltip, Duration?>(
  'showDuration',
  (widget) => widget.showDuration,
);

/// Filters [Tooltip]s by what they show and when.
extension TooltipSelector on WidgetSelector<Tooltip> {
  /// Finds the [Tooltip]s that show exactly [message].
  ///
  /// A [Tooltip.richMessage] counts as its plain text.
  ///
  /// ```dart
  /// spot<Tooltip>().withMessage('Delete').existsOnce();
  /// ```
  @useResult
  WidgetSelector<Tooltip> withMessage(String message) {
    return withWidgetProp(prop: _message, match: equalsOrNull(message));
  }

  /// Finds the [Tooltip]s whose message matches [match].
  ///
  /// ```dart
  /// spot<Tooltip>().whereMessage((it) => it.startsWith('Delete')).existsOnce();
  /// ```
  @useResult
  WidgetSelector<Tooltip> whereMessage(MatchProp<String> match) {
    return withWidgetProp(prop: _message, match: match);
  }

  /// Finds the [Tooltip]s that open on [triggerMode].
  ///
  /// Only matches a [Tooltip.triggerMode] set on the widget, not the one
  /// inherited from the `TooltipTheme`.
  @useResult
  WidgetSelector<Tooltip> withTriggerMode(TooltipTriggerMode triggerMode) {
    return withWidgetProp(prop: _triggerMode, match: equalsOrNull(triggerMode));
  }
}

/// Asserts what a [Tooltip] shows and when.
extension TooltipMatcher on WidgetMatcher<Tooltip> {
  /// Asserts that the tooltip shows exactly [message].
  ///
  /// A [Tooltip.richMessage] counts as its plain text.
  ///
  /// ```dart
  /// spot<IconButton>().spot<Tooltip>().existsOnce().hasMessage('Delete');
  /// ```
  WidgetMatcher<Tooltip> hasMessage(String? message) {
    return hasWidgetProp(prop: _message, match: equalsOrNull(message));
  }

  /// Asserts that the tooltip message matches [match].
  WidgetMatcher<Tooltip> hasMessageWhere(MatchProp<String> match) {
    return hasWidgetProp(prop: _message, match: match);
  }

  /// The message the tooltip shows, the plain text of a
  /// [Tooltip.richMessage] included.
  String? getMessage() => getWidgetProp(_message);

  /// Asserts that the tooltip opens on [triggerMode].
  ///
  /// `null` when the widget leaves it to the `TooltipTheme`.
  WidgetMatcher<Tooltip> hasTriggerMode(TooltipTriggerMode? triggerMode) {
    return hasWidgetProp(prop: _triggerMode, match: equalsOrNull(triggerMode));
  }

  /// Asserts how long a pointer has to hover before the tooltip shows.
  ///
  /// `null` when the widget leaves it to the `TooltipTheme`.
  WidgetMatcher<Tooltip> hasWaitDuration(Duration? waitDuration) {
    return hasWidgetProp(
      prop: _waitDuration,
      match: equalsOrNull(waitDuration),
    );
  }

  /// Asserts the condition [match] on [Tooltip.waitDuration].
  WidgetMatcher<Tooltip> hasWaitDurationWhere(MatchProp<Duration> match) {
    return hasWidgetProp(prop: _waitDuration, match: match);
  }

  /// Asserts how long the tooltip stays after a long press or tap.
  ///
  /// `null` when the widget leaves it to the `TooltipTheme`.
  WidgetMatcher<Tooltip> hasShowDuration(Duration? showDuration) {
    return hasWidgetProp(
      prop: _showDuration,
      match: equalsOrNull(showDuration),
    );
  }

  /// Asserts the condition [match] on [Tooltip.showDuration].
  WidgetMatcher<Tooltip> hasShowDurationWhere(MatchProp<Duration> match) {
    return hasWidgetProp(prop: _showDuration, match: match);
  }
}

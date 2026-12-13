// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';
import 'package:spot_material/src/widget_text.dart';

final _contentText = widgetProp<SnackBar, String?>(
  'contentText',
  (widget) => plainTextOf(widget.content),
);
final _actionLabel = widgetProp<SnackBar, String?>(
  'actionLabel',
  (widget) => widget.action?.label,
);
final _duration = widgetProp<SnackBar, Duration?>(
  'duration',
  (widget) => widget.duration,
);
// shortcut: reads Theme.snackBarTheme like Flutter 3.32 and misses a
// SnackBarTheme widget above the snack bar, switch to SnackBarTheme.of once
// the minimum Flutter version has it.
final _closeIcon = elementProp<bool>('closeIcon', (element) {
  final widget = element.widget as SnackBar;
  return widget.showCloseIcon ??
      Theme.of(element).snackBarTheme.showCloseIcon ??
      false;
});

/// Filters [SnackBar]s by their content, action and close icon.
///
/// To find a snack bar by any text it shows, including content that is not a
/// plain [Text], select the text as a child:
///
/// ```dart
/// spot<SnackBar>(children: [spotText('Message archived')]).existsOnce();
/// ```
extension SnackBarSelector on WidgetSelector<SnackBar> {
  /// Finds the [SnackBar]s whose content is a [Text] showing exactly
  /// [contentText].
  ///
  /// A [Text.rich] content counts as its plain text.
  ///
  /// ```dart
  /// spot<SnackBar>().withContentText('Message archived').existsOnce();
  /// ```
  @useResult
  WidgetSelector<SnackBar> withContentText(String contentText) {
    return withWidgetProp(prop: _contentText, match: equalsOrNull(contentText));
  }

  /// Finds the [SnackBar]s whose [Text] content matches [match].
  @useResult
  WidgetSelector<SnackBar> whereContentText(MatchProp<String> match) {
    return withWidgetProp(prop: _contentText, match: match);
  }

  /// Finds the [SnackBar]s whose [SnackBarAction.label] is [actionLabel].
  ///
  /// ```dart
  /// spot<SnackBar>().withActionLabel('Undo').existsOnce();
  /// ```
  @useResult
  WidgetSelector<SnackBar> withActionLabel(String actionLabel) {
    return withWidgetProp(prop: _actionLabel, match: equalsOrNull(actionLabel));
  }

  /// Finds the [SnackBar]s whose [SnackBarAction.label] matches [match].
  @useResult
  WidgetSelector<SnackBar> whereActionLabel(MatchProp<String> match) {
    return withWidgetProp(prop: _actionLabel, match: match);
  }

  /// Finds the [SnackBar]s that show a close icon (`true`) or not (`false`).
  ///
  /// Resolves [SnackBar.showCloseIcon] like Flutter does: the widget, then
  /// the [SnackBarThemeData], then `false`.
  @useResult
  WidgetSelector<SnackBar> withCloseIcon(bool closeIcon) {
    return withElementProp(prop: _closeIcon, match: equalsOrNull(closeIcon));
  }
}

/// Asserts the content, action and timing of a [SnackBar].
extension SnackBarMatcher on WidgetMatcher<SnackBar> {
  /// Asserts that the content is a [Text] showing exactly [contentText].
  ///
  /// A [Text.rich] content counts as its plain text, any other content
  /// widget as `null`.
  ///
  /// ```dart
  /// spot<SnackBar>().existsOnce().hasContentText('Message archived');
  /// ```
  WidgetMatcher<SnackBar> hasContentText(String? contentText) {
    return hasWidgetProp(prop: _contentText, match: equalsOrNull(contentText));
  }

  /// Asserts that the [Text] content matches [match].
  WidgetMatcher<SnackBar> hasContentTextWhere(MatchProp<String> match) {
    return hasWidgetProp(prop: _contentText, match: match);
  }

  /// The text of the [Text] content, `null` for any other content widget.
  String? getContentText() => getWidgetProp(_contentText);

  /// Asserts that the [SnackBarAction.label] is [actionLabel], or that the
  /// snack bar has no action when `null`.
  ///
  /// ```dart
  /// spot<SnackBar>().existsOnce().hasActionLabel('Undo');
  /// ```
  WidgetMatcher<SnackBar> hasActionLabel(String? actionLabel) {
    return hasWidgetProp(prop: _actionLabel, match: equalsOrNull(actionLabel));
  }

  /// Asserts that the [SnackBarAction.label] matches [match].
  WidgetMatcher<SnackBar> hasActionLabelWhere(MatchProp<String> match) {
    return hasWidgetProp(prop: _actionLabel, match: match);
  }

  /// The [SnackBarAction.label], `null` without an action.
  String? getActionLabel() => getWidgetProp(_actionLabel);

  /// Asserts that [SnackBar.duration] is [duration].
  ///
  /// Only the value set on the widget. A snack bar may stay longer, e.g.
  /// while accessibility navigation is on, or when it persists because it
  /// has an action.
  WidgetMatcher<SnackBar> hasDuration(Duration duration) {
    return hasWidgetProp(prop: _duration, match: equalsOrNull(duration));
  }

  /// Asserts that [SnackBar.duration] matches [match].
  ///
  /// ```dart
  /// spot<SnackBar>().existsOnce().hasDurationWhere(
  ///   (it) => it.isGreaterThan(const Duration(seconds: 3)),
  /// );
  /// ```
  WidgetMatcher<SnackBar> hasDurationWhere(MatchProp<Duration> match) {
    return hasWidgetProp(prop: _duration, match: match);
  }

  /// The [SnackBar.duration] set on the widget.
  Duration getDuration() => getWidgetProp(_duration)!;

  /// Asserts that the snack bar shows a close icon.
  ///
  /// Resolves [SnackBar.showCloseIcon] like Flutter does: the widget, then
  /// the [SnackBarThemeData], then `false`.
  WidgetMatcher<SnackBar> hasCloseIcon() {
    return hasElementProp(prop: _closeIcon, match: (it) => it.isTrue());
  }

  /// Asserts that the snack bar shows no close icon.
  WidgetMatcher<SnackBar> hasNoCloseIcon() {
    return hasElementProp(prop: _closeIcon, match: (it) => it.isFalse());
  }
}

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';
import 'package:spot_material/src/widget_text.dart';

final _titleText = widgetProp<AppBar, String?>(
  'titleText',
  (widget) => plainTextOf(widget.title),
);
// Resolved like AppBar._getEffectiveCenterTitle: widget, theme, platform.
final _titleCentered = elementProp<bool>('titleCentered', (element) {
  final widget = element.widget as AppBar;
  final centerTitle = widget.centerTitle ?? AppBarTheme.of(element).centerTitle;
  if (centerTitle != null) {
    return centerTitle;
  }
  return switch (Theme.of(element).platform) {
    TargetPlatform.iOS || TargetPlatform.macOS =>
      widget.actions == null || widget.actions!.length < 2,
    _ => false,
  };
});

/// Filters [AppBar]s by their title.
///
/// To check for a back, close or drawer button, select it below the app bar:
///
/// ```dart
/// spot<AppBar>().spot<BackButton>().existsOnce();
/// ```
extension AppBarSelector on WidgetSelector<AppBar> {
  /// Finds the [AppBar]s whose title is a [Text] showing exactly [titleText].
  ///
  /// A [Text.rich] title counts as its plain text. For any other title
  /// widget, select its text as a child instead, which also matches text in
  /// the actions:
  ///
  /// ```dart
  /// spot<AppBar>().withTitleText('Inbox').existsOnce();
  /// spot<AppBar>(children: [spotText('Inbox')]).existsOnce();
  /// ```
  @useResult
  WidgetSelector<AppBar> withTitleText(String titleText) {
    return withWidgetProp(prop: _titleText, match: equalsOrNull(titleText));
  }

  /// Finds the [AppBar]s whose [Text] title matches [match].
  ///
  /// ```dart
  /// spot<AppBar>().whereTitleText((it) => it.startsWith('In')).existsOnce();
  /// ```
  @useResult
  WidgetSelector<AppBar> whereTitleText(MatchProp<String> match) {
    return withWidgetProp(prop: _titleText, match: match);
  }

  /// Finds the [AppBar]s that center their title (`true`) or align it to the
  /// start (`false`).
  ///
  /// Resolves [AppBar.centerTitle] like Flutter does: the widget, then the
  /// [AppBarTheme], then the platform default.
  @useResult
  WidgetSelector<AppBar> withTitleCentered(bool centered) {
    return withElementProp(prop: _titleCentered, match: equalsOrNull(centered));
  }
}

/// Asserts the title of an [AppBar].
extension AppBarMatcher on WidgetMatcher<AppBar> {
  /// Asserts that the title is a [Text] showing exactly [titleText].
  ///
  /// A [Text.rich] title counts as its plain text, any other title widget
  /// as `null`.
  ///
  /// ```dart
  /// spot<AppBar>().existsOnce().hasTitleText('Inbox');
  /// ```
  WidgetMatcher<AppBar> hasTitleText(String? titleText) {
    return hasWidgetProp(prop: _titleText, match: equalsOrNull(titleText));
  }

  /// Asserts that the [Text] title matches [match].
  WidgetMatcher<AppBar> hasTitleTextWhere(MatchProp<String> match) {
    return hasWidgetProp(prop: _titleText, match: match);
  }

  /// The text of the [Text] title, `null` for any other title widget.
  String? getTitleText() => getWidgetProp(_titleText);

  /// Asserts that the title is centered.
  ///
  /// Resolves [AppBar.centerTitle] like Flutter does: the widget, then the
  /// [AppBarTheme], then the platform default.
  WidgetMatcher<AppBar> isTitleCentered() {
    return hasElementProp(prop: _titleCentered, match: (it) => it.isTrue());
  }

  /// Asserts that the title is aligned to the start.
  WidgetMatcher<AppBar> isTitleNotCentered() {
    return hasElementProp(prop: _titleCentered, match: (it) => it.isFalse());
  }
}

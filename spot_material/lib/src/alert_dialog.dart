// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';
import 'package:spot_material/src/widget_text.dart';

final _titleText = widgetProp<AlertDialog, String?>(
  'titleText',
  (widget) => plainTextOf(widget.title),
);
final _contentText = widgetProp<AlertDialog, String?>(
  'contentText',
  (widget) => plainTextOf(widget.content),
);

/// Filters [AlertDialog]s by their title and content.
///
/// To find a dialog by any text it shows, including a title or content that
/// is not a plain [Text], select the text as a child. Select its actions the
/// same way:
///
/// ```dart
/// spot<AlertDialog>(children: [spotText('Delete file?')]).existsOnce();
/// spot<AlertDialog>().spot<TextButton>().spotText('Cancel').existsOnce();
/// ```
extension AlertDialogSelector on WidgetSelector<AlertDialog> {
  /// Finds the [AlertDialog]s whose title is a [Text] showing exactly
  /// [titleText].
  ///
  /// A [Text.rich] title counts as its plain text.
  ///
  /// ```dart
  /// spot<AlertDialog>().withTitleText('Delete file?').existsOnce();
  /// ```
  @useResult
  WidgetSelector<AlertDialog> withTitleText(String titleText) {
    return withWidgetProp(prop: _titleText, match: equalsOrNull(titleText));
  }

  /// Finds the [AlertDialog]s whose [Text] title matches [match].
  @useResult
  WidgetSelector<AlertDialog> whereTitleText(MatchProp<String> match) {
    return withWidgetProp(prop: _titleText, match: match);
  }

  /// Finds the [AlertDialog]s whose content is a [Text] showing exactly
  /// [contentText].
  ///
  /// A [Text.rich] content counts as its plain text.
  @useResult
  WidgetSelector<AlertDialog> withContentText(String contentText) {
    return withWidgetProp(prop: _contentText, match: equalsOrNull(contentText));
  }

  /// Finds the [AlertDialog]s whose [Text] content matches [match].
  ///
  /// ```dart
  /// spot<AlertDialog>()
  ///     .whereContentText((it) => it.contains('cannot be undone'))
  ///     .existsOnce();
  /// ```
  @useResult
  WidgetSelector<AlertDialog> whereContentText(MatchProp<String> match) {
    return withWidgetProp(prop: _contentText, match: match);
  }
}

/// Asserts the title and content of an [AlertDialog].
extension AlertDialogMatcher on WidgetMatcher<AlertDialog> {
  /// Asserts that the title is a [Text] showing exactly [titleText].
  ///
  /// A [Text.rich] title counts as its plain text, any other title widget
  /// as `null`.
  ///
  /// ```dart
  /// spot<AlertDialog>().existsOnce().hasTitleText('Delete file?');
  /// ```
  WidgetMatcher<AlertDialog> hasTitleText(String? titleText) {
    return hasWidgetProp(prop: _titleText, match: equalsOrNull(titleText));
  }

  /// Asserts that the [Text] title matches [match].
  WidgetMatcher<AlertDialog> hasTitleTextWhere(MatchProp<String> match) {
    return hasWidgetProp(prop: _titleText, match: match);
  }

  /// The text of the [Text] title, `null` for any other title widget.
  String? getTitleText() => getWidgetProp(_titleText);

  /// Asserts that the content is a [Text] showing exactly [contentText].
  ///
  /// A [Text.rich] content counts as its plain text, any other content
  /// widget as `null`.
  WidgetMatcher<AlertDialog> hasContentText(String? contentText) {
    return hasWidgetProp(prop: _contentText, match: equalsOrNull(contentText));
  }

  /// Asserts that the [Text] content matches [match].
  WidgetMatcher<AlertDialog> hasContentTextWhere(MatchProp<String> match) {
    return hasWidgetProp(prop: _contentText, match: match);
  }

  /// The text of the [Text] content, `null` for any other content widget.
  String? getContentText() => getWidgetProp(_contentText);
}

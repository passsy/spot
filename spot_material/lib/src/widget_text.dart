import 'package:flutter/widgets.dart';

/// The plain text of [widget] when it is a [Text] or [Text.rich], otherwise
/// `null`.
///
/// Not exported, shared by the matchers that read a title, content or label
/// slot.
String? plainTextOf(Widget? widget) {
  if (widget is! Text) {
    return null;
  }
  return widget.data ?? widget.textSpan?.toPlainText();
}

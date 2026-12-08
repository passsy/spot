// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';
import 'package:spot_material/src/text_field.dart' show findEditableText;

final _selectionEnabled = widgetProp<SelectableText, bool?>(
  'selectionEnabled',
  (widget) => widget.enableInteractiveSelection,
);
// The selection lives in the controller private to the SelectableText state,
// which it hands to the EditableText below.
final _selectedText = elementProp<String>('selectedText', (element) {
  final controller = findEditableText(element).controller;
  final selection = controller.selection;
  if (!selection.isValid) {
    return '';
  }
  return selection.textInside(controller.text);
});

/// Filters [SelectableText]s by whether the user can select their text.
///
/// To find a [SelectableText] by its text use `spotText('Terms')`, which
/// covers [SelectableText] like any other text widget.
extension SelectableTextSelector on WidgetSelector<SelectableText> {
  /// Finds the [SelectableText]s the user can select, or with `false` the
  /// ones with [SelectableText.enableInteractiveSelection] turned off.
  ///
  /// ```dart
  /// spot<SelectableText>().withSelectionEnabled(true).existsOnce();
  /// ```
  @useResult
  WidgetSelector<SelectableText> withSelectionEnabled(bool selectionEnabled) {
    return withWidgetProp(
      prop: _selectionEnabled,
      match: equalsOrNull(selectionEnabled),
    );
  }
}

/// Asserts the selection of a [SelectableText].
///
/// Assert its text with `spotText('Terms').existsOnce().hasText('Terms')`.
extension SelectableTextMatcher on WidgetMatcher<SelectableText> {
  /// Asserts that the user can select the text.
  WidgetMatcher<SelectableText> isSelectionEnabled() {
    return hasWidgetProp(prop: _selectionEnabled, match: (it) => it.isTrue());
  }

  /// Asserts that [SelectableText.enableInteractiveSelection] is turned off.
  WidgetMatcher<SelectableText> isSelectionDisabled() {
    return hasWidgetProp(prop: _selectionEnabled, match: (it) => it.isFalse());
  }

  /// Asserts that exactly [selectedText] is selected, an empty string when
  /// nothing is.
  ///
  /// ```dart
  /// await tester.longPress(spot<SelectableText>().finder);
  /// spot<SelectableText>().existsOnce().hasSelectedText('Terms');
  /// ```
  WidgetMatcher<SelectableText> hasSelectedText(String selectedText) {
    return hasElementProp(
      prop: _selectedText,
      match: (it) => it.equals(selectedText),
    );
  }

  /// Asserts that the selected text matches [match].
  WidgetMatcher<SelectableText> hasSelectedTextWhere(MatchProp<String> match) {
    return hasElementProp(prop: _selectedText, match: match);
  }

  /// The selected text, an empty string when nothing is selected.
  String getSelectedText() => getElementProp(_selectedText);
}

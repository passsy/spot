// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

/// The [EditableText] that [element] builds, the one holding the controller
/// with the current text and selection.
///
/// Not exported, shared with `selectable_text.dart`.
EditableText findEditableText(Element element) {
  EditableText? found;
  void visit(Element child) {
    if (found != null) {
      return;
    }
    final widget = child.widget;
    if (widget is EditableText) {
      found = widget;
      return;
    }
    if (widget is TextField) {
      // a field in the decoration, e.g. its icon, has its own text
      return;
    }
    child.visitChildren(visit);
  }

  element.visitChildren(visit);
  if (found == null) {
    throw StateError('No EditableText below ${element.widget}');
  }
  return found!;
}

// Reads the EditableText, because without TextField.controller the text lives
// in a controller private to the TextField state.
final _text = elementProp<String>(
  'text',
  (element) => findEditableText(element).controller.text,
);
final _focused = elementProp<bool>(
  'focused',
  (element) => findEditableText(element).focusNode.hasFocus,
);
final _hintText = widgetProp<TextField, String?>(
  'hintText',
  (widget) => widget.decoration?.hintText,
);
final _labelText = widgetProp<TextField, String?>(
  'labelText',
  (widget) => widget.decoration?.labelText,
);
final _helperText = widgetProp<TextField, String?>(
  'helperText',
  (widget) => widget.decoration?.helperText,
);
final _errorText = widgetProp<TextField, String?>(
  'errorText',
  (widget) => widget.decoration?.errorText,
);
final _enabled = widgetProp<TextField, bool?>(
  'enabled',
  (widget) => widget.enabled ?? widget.decoration?.enabled ?? true,
);
final _obscureText = widgetProp<TextField, bool?>(
  'obscureText',
  (widget) => widget.obscureText,
);
final _readOnly = widgetProp<TextField, bool?>(
  'readOnly',
  (widget) => widget.readOnly,
);
final _maxLength = widgetProp<TextField, int?>(
  'maxLength',
  (widget) => widget.maxLength,
);
final _keyboardType = widgetProp<TextField, TextInputType?>(
  'keyboardType',
  (widget) => widget.keyboardType,
);
final _textInputAction = widgetProp<TextField, TextInputAction?>(
  'textInputAction',
  (widget) => widget.textInputAction,
);

/// Filters [TextField]s by their text, decoration and input state.
///
/// A [TextFormField] builds a [TextField], so `spot<TextField>()` finds it
/// too, including the error text of a failed validation.
extension TextFieldSelector on WidgetSelector<TextField> {
  /// Finds the [TextField]s that currently contain exactly [text].
  ///
  /// Reads the text the user entered, also when [TextField.controller] is
  /// null.
  ///
  /// ```dart
  /// spot<TextField>().withText('alice@example.com').existsOnce();
  /// ```
  @useResult
  WidgetSelector<TextField> withText(String text) {
    return whereText((it) => it.equals(text));
  }

  /// Finds the [TextField]s whose current text matches [match].
  ///
  /// ```dart
  /// spot<TextField>().whereText((it) => it.contains('@')).existsOnce();
  /// ```
  @useResult
  WidgetSelector<TextField> whereText(MatchProp<String> match) {
    return withElementProp(prop: _text, match: match);
  }

  /// Finds the [TextField]s whose [InputDecoration.hintText] is [hintText].
  ///
  /// ```dart
  /// spot<TextField>().withHintText('Email').existsOnce();
  /// ```
  @useResult
  WidgetSelector<TextField> withHintText(String hintText) {
    return withWidgetProp(prop: _hintText, match: equalsOrNull(hintText));
  }

  /// Finds the [TextField]s whose [InputDecoration.hintText] matches [match].
  @useResult
  WidgetSelector<TextField> whereHintText(MatchProp<String> match) {
    return withWidgetProp(prop: _hintText, match: match);
  }

  /// Finds the [TextField]s whose [InputDecoration.labelText] is [labelText].
  ///
  /// A label set as [InputDecoration.label] widget is not matched.
  ///
  /// ```dart
  /// spot<TextField>().withLabelText('Password').existsOnce();
  /// ```
  @useResult
  WidgetSelector<TextField> withLabelText(String labelText) {
    return withWidgetProp(prop: _labelText, match: equalsOrNull(labelText));
  }

  /// Finds the [TextField]s whose [InputDecoration.labelText] matches [match].
  @useResult
  WidgetSelector<TextField> whereLabelText(MatchProp<String> match) {
    return withWidgetProp(prop: _labelText, match: match);
  }

  /// Finds the [TextField]s whose [InputDecoration.helperText] is
  /// [helperText].
  @useResult
  WidgetSelector<TextField> withHelperText(String helperText) {
    return withWidgetProp(prop: _helperText, match: equalsOrNull(helperText));
  }

  /// Finds the [TextField]s whose [InputDecoration.helperText] matches
  /// [match].
  @useResult
  WidgetSelector<TextField> whereHelperText(MatchProp<String> match) {
    return withWidgetProp(prop: _helperText, match: match);
  }

  /// Finds the [TextField]s that show the error [errorText].
  ///
  /// Pass `null` to find the fields without an error.
  ///
  /// ```dart
  /// spot<TextField>().withErrorText('Required').existsOnce();
  /// ```
  @useResult
  WidgetSelector<TextField> withErrorText(String errorText) {
    return withWidgetProp(prop: _errorText, match: equalsOrNull(errorText));
  }

  /// Finds the [TextField]s whose [InputDecoration.errorText] matches [match].
  @useResult
  WidgetSelector<TextField> whereErrorText(MatchProp<String> match) {
    return withWidgetProp(prop: _errorText, match: match);
  }

  /// Finds the [TextField]s that accept input, or with `false` the disabled
  /// ones.
  ///
  /// A field is enabled unless [TextField.enabled] or
  /// [InputDecoration.enabled] is `false`.
  ///
  /// ```dart
  /// spot<TextField>().withEnabled(false).doesNotExist();
  /// ```
  @useResult
  WidgetSelector<TextField> withEnabled(bool enabled) {
    return withWidgetProp(prop: _enabled, match: equalsOrNull(enabled));
  }

  /// Finds the [TextField]s that hide their text, like password fields, or
  /// with `false` the ones that show it.
  ///
  /// ```dart
  /// spot<TextField>().withObscured(true).existsOnce();
  /// ```
  @useResult
  WidgetSelector<TextField> withObscured(bool obscured) {
    return withWidgetProp(prop: _obscureText, match: equalsOrNull(obscured));
  }

  /// Finds the [TextField]s whose text can't be changed, or with `false`
  /// the editable ones.
  @useResult
  WidgetSelector<TextField> withReadOnly(bool readOnly) {
    return withWidgetProp(prop: _readOnly, match: equalsOrNull(readOnly));
  }

  /// Finds the [TextField]s limited to [maxLength] characters.
  ///
  /// Pass `null` to find the fields without a limit.
  @useResult
  WidgetSelector<TextField> withMaxLength(int maxLength) {
    return withWidgetProp(prop: _maxLength, match: equalsOrNull(maxLength));
  }

  /// Finds the [TextField]s that open the [keyboardType] keyboard.
  ///
  /// ```dart
  /// spot<TextField>()
  ///     .withKeyboardType(TextInputType.emailAddress)
  ///     .existsOnce();
  /// ```
  @useResult
  WidgetSelector<TextField> withKeyboardType(TextInputType keyboardType) {
    return withWidgetProp(
      prop: _keyboardType,
      match: equalsOrNull(keyboardType),
    );
  }

  /// Finds the [TextField]s whose keyboard action button is
  /// [textInputAction].
  ///
  /// Only matches a [TextField.textInputAction] set on the widget, not the
  /// default the platform picks when it is null.
  @useResult
  WidgetSelector<TextField> withTextInputAction(
    TextInputAction textInputAction,
  ) {
    return withWidgetProp(
      prop: _textInputAction,
      match: equalsOrNull(textInputAction),
    );
  }
}

/// Asserts the text, decoration and input state of a [TextField].
extension TextFieldMatcher on WidgetMatcher<TextField> {
  /// Asserts that the field currently contains exactly [text].
  ///
  /// Reads the text the user entered, also when [TextField.controller] is
  /// null.
  ///
  /// ```dart
  /// await act.enterText(spot<TextField>(), 'Alice');
  /// spot<TextField>().existsOnce().hasText('Alice');
  /// ```
  WidgetMatcher<TextField> hasText(String text) {
    return hasElementProp(prop: _text, match: (it) => it.equals(text));
  }

  /// Asserts that the current text matches [match].
  WidgetMatcher<TextField> hasTextWhere(MatchProp<String> match) {
    return hasElementProp(prop: _text, match: match);
  }

  /// The text the field currently contains.
  String getText() => getElementProp(_text);

  /// Asserts that the field has the keyboard focus, e.g. after
  /// `act.tap(spot<TextField>())`.
  WidgetMatcher<TextField> isFocused() {
    return hasElementProp(prop: _focused, match: (it) => it.isTrue());
  }

  /// Asserts that the field does not have the keyboard focus.
  WidgetMatcher<TextField> isNotFocused() {
    return hasElementProp(prop: _focused, match: (it) => it.isFalse());
  }

  /// Asserts that [InputDecoration.hintText] is [hintText].
  WidgetMatcher<TextField> hasHintText(String? hintText) {
    return hasWidgetProp(prop: _hintText, match: equalsOrNull(hintText));
  }

  /// Asserts that [InputDecoration.hintText] matches [match].
  WidgetMatcher<TextField> hasHintTextWhere(MatchProp<String> match) {
    return hasWidgetProp(prop: _hintText, match: match);
  }

  /// The [InputDecoration.hintText] of the field.
  String? getHintText() => getWidgetProp(_hintText);

  /// Asserts that [InputDecoration.labelText] is [labelText].
  ///
  /// A label set as [InputDecoration.label] widget counts as `null`.
  WidgetMatcher<TextField> hasLabelText(String? labelText) {
    return hasWidgetProp(prop: _labelText, match: equalsOrNull(labelText));
  }

  /// Asserts that [InputDecoration.labelText] matches [match].
  WidgetMatcher<TextField> hasLabelTextWhere(MatchProp<String> match) {
    return hasWidgetProp(prop: _labelText, match: match);
  }

  /// The [InputDecoration.labelText] of the field.
  String? getLabelText() => getWidgetProp(_labelText);

  /// Asserts that [InputDecoration.helperText] is [helperText].
  WidgetMatcher<TextField> hasHelperText(String? helperText) {
    return hasWidgetProp(prop: _helperText, match: equalsOrNull(helperText));
  }

  /// Asserts that [InputDecoration.helperText] matches [match].
  WidgetMatcher<TextField> hasHelperTextWhere(MatchProp<String> match) {
    return hasWidgetProp(prop: _helperText, match: match);
  }

  /// The [InputDecoration.helperText] of the field.
  String? getHelperText() => getWidgetProp(_helperText);

  /// Asserts that the field shows the error [errorText], or no error when
  /// `null`.
  ///
  /// Covers the validation error of a [TextFormField] as well.
  ///
  /// ```dart
  /// spot<TextField>().existsOnce().hasErrorText('Required');
  /// ```
  WidgetMatcher<TextField> hasErrorText(String? errorText) {
    return hasWidgetProp(prop: _errorText, match: equalsOrNull(errorText));
  }

  /// Asserts that [InputDecoration.errorText] matches [match].
  WidgetMatcher<TextField> hasErrorTextWhere(MatchProp<String> match) {
    return hasWidgetProp(prop: _errorText, match: match);
  }

  /// The error the field shows, `null` without one.
  String? getErrorText() => getWidgetProp(_errorText);

  /// Asserts that the field accepts input.
  ///
  /// A field is enabled unless [TextField.enabled] or
  /// [InputDecoration.enabled] is `false`.
  WidgetMatcher<TextField> isEnabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isTrue());
  }

  /// Asserts that the field is disabled.
  WidgetMatcher<TextField> isDisabled() {
    return hasWidgetProp(prop: _enabled, match: (it) => it.isFalse());
  }

  /// Asserts that the field hides its text, like a password field.
  WidgetMatcher<TextField> isObscured() {
    return hasWidgetProp(prop: _obscureText, match: (it) => it.isTrue());
  }

  /// Asserts that the field shows its text in plain.
  WidgetMatcher<TextField> isNotObscured() {
    return hasWidgetProp(prop: _obscureText, match: (it) => it.isFalse());
  }

  /// Asserts that the text of the field can't be changed.
  WidgetMatcher<TextField> isReadOnly() {
    return hasWidgetProp(prop: _readOnly, match: (it) => it.isTrue());
  }

  /// Asserts that the text of the field can be changed.
  ///
  /// Says nothing about whether the field is enabled, see [isEnabled].
  WidgetMatcher<TextField> isNotReadOnly() {
    return hasWidgetProp(prop: _readOnly, match: (it) => it.isFalse());
  }

  /// Asserts that the field is limited to [maxLength] characters, or
  /// unlimited when `null`.
  WidgetMatcher<TextField> hasMaxLength(int? maxLength) {
    return hasWidgetProp(prop: _maxLength, match: equalsOrNull(maxLength));
  }

  /// The [TextField.maxLength] of the field, `null` without a limit.
  int? getMaxLength() => getWidgetProp(_maxLength);

  /// Asserts that the field opens the [keyboardType] keyboard.
  WidgetMatcher<TextField> hasKeyboardType(TextInputType keyboardType) {
    return hasWidgetProp(
      prop: _keyboardType,
      match: equalsOrNull(keyboardType),
    );
  }

  /// The keyboard the field opens.
  TextInputType getKeyboardType() => getWidgetProp(_keyboardType)!;

  /// Asserts that the keyboard action button is [textInputAction].
  ///
  /// `null` when the widget leaves it to the platform default.
  WidgetMatcher<TextField> hasTextInputAction(
    TextInputAction? textInputAction,
  ) {
    return hasWidgetProp(
      prop: _textInputAction,
      match: equalsOrNull(textInputAction),
    );
  }

  /// The [TextField.textInputAction] set on the widget.
  TextInputAction? getTextInputAction() => getWidgetProp(_textInputAction);
}

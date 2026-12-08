// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';
import 'package:spot_material/src/text_field.dart';
import 'package:spot_material/src/widget_text.dart';

// DropdownMenu keeps no selected value, only the label of the picked entry in
// the text of its TextField, whose controller may be private to the state.
final _text = elementProp<String>('text', (element) {
  Element? field;
  void visit(Element child) {
    if (field != null) {
      return;
    }
    if (child.widget is TextField) {
      field = child;
      return;
    }
    child.visitChildren(visit);
  }

  element.visitChildren(visit);
  if (field == null) {
    throw StateError('No TextField below ${element.widget}');
  }
  return findEditableText(field!).controller.text;
});

// The props are functions, because a top-level field can't be generic over T.
NamedWidgetProp<DropdownMenu<T>, T?> _initialSelection<T>() {
  return widgetProp('initialSelection', (widget) => widget.initialSelection);
}

NamedWidgetProp<DropdownMenu<T>, String?> _labelText<T>() {
  return widgetProp('labelText', (widget) => plainTextOf(widget.label));
}

NamedWidgetProp<DropdownMenu<T>, bool?> _enabled<T>() {
  return widgetProp('enabled', (widget) => widget.enabled);
}

/// Filters [DropdownMenu]s by their text, label, initial selection and state.
///
/// Select them with their value type, e.g. `spot<DropdownMenu<String>>()`.
extension DropdownMenuSelector<T> on WidgetSelector<DropdownMenu<T>> {
  /// Finds the dropdown menus whose text field contains exactly [text].
  ///
  /// After the user picks an entry, the text is its
  /// [DropdownMenuEntry.label].
  ///
  /// ```dart
  /// spot<DropdownMenu<String>>().withText('Banana').existsOnce();
  /// ```
  @useResult
  WidgetSelector<DropdownMenu<T>> withText(String text) {
    return whereText((it) => it.equals(text));
  }

  /// Finds the dropdown menus whose text matches [match].
  @useResult
  WidgetSelector<DropdownMenu<T>> whereText(MatchProp<String> match) {
    return withElementProp(prop: _text, match: match);
  }

  /// Finds the dropdown menus whose [DropdownMenu.label] is the [Text]
  /// [labelText].
  ///
  /// ```dart
  /// spot<DropdownMenu<String>>().withLabelText('Fruit').existsOnce();
  /// ```
  @useResult
  WidgetSelector<DropdownMenu<T>> withLabelText(String labelText) {
    return withWidgetProp(
      prop: _labelText<T>(),
      match: equalsOrNull(labelText),
    );
  }

  /// Finds the dropdown menus whose label text matches [match].
  @useResult
  WidgetSelector<DropdownMenu<T>> whereLabelText(MatchProp<String> match) {
    return withWidgetProp(prop: _labelText<T>(), match: match);
  }

  /// Finds the dropdown menus created with [DropdownMenu.initialSelection]
  /// [initialSelection].
  ///
  /// Does not follow what the user picks later, use [withText] for that.
  @useResult
  WidgetSelector<DropdownMenu<T>> withInitialSelection(T initialSelection) {
    return withWidgetProp(
      prop: _initialSelection<T>(),
      match: equalsOrNull(initialSelection),
    );
  }

  /// Finds the dropdown menus that accept input, or with `false` the
  /// disabled ones.
  @useResult
  WidgetSelector<DropdownMenu<T>> withEnabled(bool enabled) {
    return withWidgetProp(prop: _enabled<T>(), match: equalsOrNull(enabled));
  }
}

/// Asserts the text, label, initial selection and state of a [DropdownMenu].
extension DropdownMenuMatcher<T> on WidgetMatcher<DropdownMenu<T>> {
  /// Asserts that the text field of the menu contains exactly [text].
  ///
  /// After the user picks an entry, the text is its
  /// [DropdownMenuEntry.label].
  ///
  /// ```dart
  /// await act.tap(spot<DropdownMenu<String>>());
  /// await act.tap(spot<MenuItemButton>().withChild(spotText('Banana')).last());
  /// spot<DropdownMenu<String>>().existsOnce().hasText('Banana');
  /// ```
  WidgetMatcher<DropdownMenu<T>> hasText(String text) {
    return hasElementProp(prop: _text, match: (it) => it.equals(text));
  }

  /// Asserts that the text of the menu matches [match].
  WidgetMatcher<DropdownMenu<T>> hasTextWhere(MatchProp<String> match) {
    return hasElementProp(prop: _text, match: match);
  }

  /// The text the text field of the menu currently contains.
  String getText() => getElementProp(_text);

  /// Asserts that [DropdownMenu.label] is the [Text] [labelText], `null`
  /// for none.
  ///
  /// A label that is no [Text] counts as `null`.
  WidgetMatcher<DropdownMenu<T>> hasLabelText(String? labelText) {
    return hasWidgetProp(prop: _labelText<T>(), match: equalsOrNull(labelText));
  }

  /// Asserts that the label text matches [match].
  WidgetMatcher<DropdownMenu<T>> hasLabelTextWhere(MatchProp<String> match) {
    return hasWidgetProp(prop: _labelText<T>(), match: match);
  }

  /// The text of [DropdownMenu.label], `null` when it is no [Text].
  String? getLabelText() => getWidgetProp(_labelText<T>());

  /// Asserts that the menu was created with [DropdownMenu.initialSelection]
  /// [initialSelection].
  ///
  /// Does not follow what the user picks later, use [hasText] for that.
  WidgetMatcher<DropdownMenu<T>> hasInitialSelection(T? initialSelection) {
    return hasWidgetProp(
      prop: _initialSelection<T>(),
      match: equalsOrNull(initialSelection),
    );
  }

  /// The [DropdownMenu.initialSelection] set on the widget.
  T? getInitialSelection() => getWidgetProp(_initialSelection<T>());

  /// Asserts that the menu accepts input, because [DropdownMenu.enabled] is
  /// `true`.
  WidgetMatcher<DropdownMenu<T>> isEnabled() {
    return hasWidgetProp(prop: _enabled<T>(), match: (it) => it.isTrue());
  }

  /// Asserts that the menu is disabled.
  WidgetMatcher<DropdownMenu<T>> isDisabled() {
    return hasWidgetProp(prop: _enabled<T>(), match: (it) => it.isFalse());
  }
}

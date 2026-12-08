import 'package:flutter/widgets.dart';
import 'package:spot/spot.dart';
import 'package:spot/src/spot/element_extensions.dart';

final _maxLines = elementProp('maxLines', _extractMaxLines);
final _textStyle = elementProp('textStyle', _extractTextStyle);

/// Matchers for the [Text] widget to make assertions about:
/// - [Text.maxLines]
/// - [Text.style]
extension EffectiveTextMatcher on WidgetMatcher<Text> {
  /// A [WidgetMatcher] for [Text] widgets that performs specific assertions by
  /// applying a custom matcher function to the `maxLines` property.
  ///
  /// #### Example:
  /// ```dart
  /// spot<Text>().withText('foo').existsOnce()
  ///   .hasEffectiveMaxLinesWhere((it) => it.isNotNull().isGreaterThan(1));
  /// ```
  /// #### See also:
  /// - [hasEffectiveMaxLines], for matching [Text] widgets by performing a
  ///   singular assertion against a fixed `maxLines` value.
  WidgetMatcher<Text> hasEffectiveMaxLinesWhere(MatchProp<int> match) {
    return hasElementProp(prop: _maxLines, match: match);
  }

  /// A [WidgetMatcher] for [Text] widgets that performs a singular assertion
  /// against a fixed `maxLines` value.
  ///
  /// #### Example:
  /// ```dart
  /// spot<Text>().withText('foo').existsOnce()
  ///   .hasEffectiveMaxLines(1);
  /// ```
  ///
  /// #### See also:
  /// - [hasEffectiveMaxLinesWhere], a matcher that performs specific assertions
  /// by applying a custom matcher function to the `maxLines` property.
  WidgetMatcher<Text> hasEffectiveMaxLines(int? value) {
    return hasEffectiveMaxLinesWhere((it) {
      if (value == null) {
        it.isNull();
      } else {
        it.equals(value);
      }
    });
  }

  /// A [WidgetMatcher] for [Text] widgets that performs specific assertions by
  /// applying a custom matcher function to [TextStyle] properties.
  ///
  /// #### Example:
  /// ```dart
  /// spot<Text>().withText('foo').existsOnce()
  ///   .hasEffectiveTextStyleWhere(
  ///             (style) => style
  ///               ..fontSize.isGreaterOrEqual(14)
  ///               ..letterSpacing.isNotNull()
  ///               ..fontStyle.equals(FontStyle.italic),
  ///           );
  /// ```
  /// #### See also:
  /// - [hasEffectiveTextStyle], for matching [Text] widgets by performing a
  ///   singular assertion against a fixed [TextStyle] value.
  WidgetMatcher<Text> hasEffectiveTextStyleWhere(MatchProp<TextStyle> match) {
    return hasElementProp(prop: _textStyle, match: match);
  }

  /// A [WidgetMatcher] for [Text] widgets that performs a singular assertion
  /// against a fixed [TextStyle] value.
  ///
  /// #### Example:
  /// ```dart
  /// final style = TextStyle(
  ///   fontSize: 20,
  ///   fontStyle: FontStyle.italic,
  ///   fontWeight: FontWeight.bold,
  ///   letterSpacing: 2,
  /// );
  /// spot<Text>().withText('foo').existsOnce().hasEffectiveTextStyle(style);
  /// ```
  /// #### See also:
  /// - [hasEffectiveTextStyleWhere], a matcher that performs specific
  ///   assertions by applying a custom matcher function to [TextStyle]
  ///   properties.
  WidgetMatcher<Text> hasEffectiveTextStyle(TextStyle? value) {
    return hasEffectiveTextStyleWhere((it) {
      if (value == null) {
        it.isNull();
      } else {
        it.equals(value);
      }
    });
  }
}

/// Conditions on the parts of a [TextStyle], with the defaults Flutter uses
/// when a part is not set.
///
/// ```dart
/// spot<Text>().existsOnce().hasEffectiveTextStyle(
///   (it) => it.fontSize.equals(14),
/// );
/// ```
extension TextStyleExpectation on Expectation<TextStyle?> {
  /// The `fontSize`, 14 when not set.
  Expectation<double> get fontSize {
    return has((it) => it.fontSize ?? 14, 'fontSize');
  }

  /// The `fontWeight`, [FontWeight.normal] when not set.
  Expectation<FontWeight> get fontWeight {
    return has((it) => it.fontWeight ?? FontWeight.normal, 'fontWeight');
  }

  /// The `fontStyle`, [FontStyle.normal] when not set.
  Expectation<FontStyle> get fontStyle {
    return has((it) => it.fontStyle ?? FontStyle.normal, 'fontStyle');
  }

  /// The `letterSpacing`, 0 when not set.
  Expectation<double> get letterSpacing {
    return has((it) => it.letterSpacing ?? 0, 'letterSpacing');
  }
}

/// Selectors for the [Text] widget based on properties like
/// - [Text.maxLines]
/// - [Text.style]
extension EffectiveTextSelector on WidgetSelector<Text> {
  /// A [WidgetSelector] for [Text] widgets that meet specified `maxLines`
  /// conditions, as defined by a custom matcher function.
  ///
  /// #### Example:
  /// ```dart
  /// spot<Text>().withEffectiveMaxLinesMatching(
  ///             (it) => it.isNotNull().isGreaterThan(1)).existsOnce();
  /// ```
  ///
  /// #### See also:
  /// - [withEffectiveMaxLines], for selecting [Text] widgets that have a fixed
  ///   `maxLines` value.
  WidgetSelector<Text> withEffectiveMaxLinesMatching(MatchProp<int?> match) {
    return withElementProp<int?>(prop: _maxLines, match: match);
  }

  /// A [WidgetSelector] for [Text] widgets with a fixed `maxLines` value.
  ///
  /// #### Example:
  /// ```dart
  /// spot<Text>().withEffectiveMaxLines(2).existsOnce();
  /// ```
  ///
  /// #### See also:
  /// - [withEffectiveMaxLinesMatching], for selecting [Text] widgets that meet
  ///   specified `maxLines` conditions, as defined by a custom matcher
  ///   function.
  WidgetSelector<Text> withEffectiveMaxLines(int? value) {
    return withEffectiveMaxLinesMatching((it) => it.equals(value));
  }

  /// A [WidgetSelector] for [Text] widgets that meet specified [TextStyle]
  /// conditions, as defined by a custom matcher function.
  ///
  /// #### Example:
  /// ```dart
  /// spot<Text>().withText('foo').withEffectiveTextStyleMatching(
  ///   (style) {
  ///     style.fontSize.isGreaterOrEqual(20);
  ///     style.fontStyle.isNotNull();
  ///     style.fontWeight.equals(FontWeight.bold);
  ///   },
  /// ).existsOnce();
  /// ```
  ///
  /// #### See also:
  /// - [withEffectiveTextStyle], for selecting [Text] widgets widgets that have
  ///   a fixed [TextStyle] value.
  WidgetSelector<Text> withEffectiveTextStyleMatching(
    MatchProp<TextStyle> match,
  ) {
    return withElementProp(prop: _textStyle, match: match);
  }

  /// A [WidgetSelector] for [Text] widgets widgets that have a fixed
  /// [TextStyle] value.
  ///
  /// #### Example:
  /// ```dart
  /// final style = TextStyle(
  ///  fontSize: 20,
  ///  fontStyle: FontStyle.italic,
  ///  fontWeight: FontWeight.bold,
  ///  letterSpacing: 2,
  /// );
  /// spot<Text>().withText('foo').withEffectiveTextStyle(style).existsOnce();
  /// ```
  ///
  /// #### See also:
  /// - [withEffectiveTextStyleMatching], for selecting [Text] widgets that meet
  ///   specified [TextStyle] conditions, as defined by a custom matcher
  ///   function.
  WidgetSelector<Text> withEffectiveTextStyle(TextStyle? value) {
    return withEffectiveTextStyleMatching((it) {
      if (value == null) {
        it.isNull();
      } else {
        it.equals(value);
      }
    });
  }
}

int? _extractMaxLines(Element element) {
  element.requireWidgetType<Text>();
  // every Text widget has a RichText child where the effective maxLines are set
  final richTextElement = element.children.firstWhere(
    (e) => e.widget is RichText,
  );
  final richText = richTextElement.widget as RichText;
  return richText.maxLines;
}

TextStyle _extractTextStyle(Element element) {
  element.requireWidgetType<Text>();
  // every Text widget has a RichText child where
  final richTextElement = element.children.firstWhere(
    (e) => e.widget is RichText,
  );
  final richText = richTextElement.widget as RichText;
  return richText.text.style!;
}

extension on Element {
  void requireWidgetType<W extends Widget>() {
    if (widget is! W) {
      throw 'Require widget of type $W but got ${widget.runtimeType} from Element $this';
    }
  }
}

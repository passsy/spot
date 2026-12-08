import 'package:flutter/widgets.dart';
import 'package:spot/spot.dart';

/// Filters a selector by a typed property of its widget.
///
/// spot core only offers [PropSelectorQueries.whereWidgetProp] with a `bool`
/// predicate, this one takes a checks condition so failures read like
/// "with message that equals 'Save'".
extension WidgetPropSelector<W extends Widget> on WidgetSelector<W> {
  /// Finds the widgets whose [prop] matches [match].
  @useResult
  WidgetSelector<W> whereProp<T>(
    NamedWidgetProp<W, T?> prop,
    MatchProp<T> match,
  ) {
    return withProp<T?>(
      widgetSelector: (subject) {
        return subject.context.nest<T?>(
          () => ['with ${prop.name}'],
          (widget) => Extracted.value(prop.get(widget)),
        );
      },
      match: match.hideNullability(),
    );
  }
}

/// `it.equals(value)`, or `it.isNull()` when [value] is null.
MatchProp<T> equalsOrNull<T>(T? value) {
  return (it) {
    if (value == null) {
      it.isNull();
    } else {
      it.equals(value);
    }
  };
}

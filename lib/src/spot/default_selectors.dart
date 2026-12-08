// ignore_for_file: public_member_api_docs

import 'package:flutter/widgets.dart';
import 'package:spot/spot.dart';

extension DefaultWidgetMatchers<W extends Widget> on WidgetMatcher<W> {
  WidgetMatcher<W> hasDepthWhere(MatchProp<int> match) {
    return hasDiagnosticProp<int>('depth', match);
  }

  WidgetMatcher<W> hasDepth(int value) {
    return hasDiagnosticProp<int>('depth', (it) => it.equals(value));
  }

  WidgetMatcher<W> hasKeyWhere(MatchProp<Key> match) {
    return hasWidgetProp(prop: widgetProp('key', (W w) => w.key), match: match);
  }

  WidgetMatcher<W> hasKey(Key? value) {
    return hasKeyWhere((it) => value == null ? it.isNull() : it.equals(value));
  }
}

extension DefaultWidgetSelectors<W extends Widget> on WidgetSelector<W> {
  @useResult
  WidgetSelector<W> whereDepth(MatchProp<int> match) {
    return withDiagnosticProp<int>('depth', match);
  }

  @useResult
  WidgetSelector<W> withDepth(int value) {
    return withDiagnosticProp<int>('depth', (it) => it.equals(value));
  }

  @useResult
  WidgetSelector<W> whereKey(MatchProp<Key> match) {
    return withWidgetProp(
      prop: widgetProp('key', (W w) => w.key),
      match: match,
    );
  }

  @useResult
  WidgetSelector<W> withKey(Key? value) {
    return whereKey((it) => value == null ? it.isNull() : it.equals(value));
  }
}

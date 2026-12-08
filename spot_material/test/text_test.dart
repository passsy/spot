// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables, deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';

/// spot's text selectors over the Material text widgets, [SelectableText] and
/// [TextFormField]. spot's own text tests cover the widgets layer.
const testTextStyle = TextStyle(color: Colors.red);

void main() {
  // does inherit TextStyle
  final treeSelectableText = _stage(children: [SelectableText('foo')]);

  group('spotText', () {
    group('SelectableText', () {
      testWidgets('SelectableText finds', (tester) async {
        await tester.pumpWidget(treeSelectableText);

        spotText('foo').existsOnce();
        spotText('foo').existsOnce().hasMaxLines(null);
      });

      testWidgets('SelectableText contains', (tester) async {
        await tester.pumpWidget(treeSelectableText);

        spotText('oo').existsOnce();
        spotText('oo').existsOnce().hasMaxLines(null);
      });

      testWidgets('SelectableText whereWidget', (tester) async {
        await tester.pumpWidget(treeSelectableText);
        final checked = [];
        spotText('foo').whereWidget((AnyText widget) {
          checked.add(widget);
          return widget.maxLines == 3;
        }, description: 'maxlines 3').doesNotExist();
        // found one item, but nothing matched maxlines 3
        expect(checked, hasLength(1));
      });

      testWidgets('SelectableText with filter', (tester) async {
        await tester.pumpWidget(treeSelectableText);
        spotText('foo')
            .whereMaxLines((it) => it.isNull())
            .whereText((it) => it.equals('foo'))
            .whereFontColor((it) => it.isNotNull())
            .existsOnce();
      });

      testWidgets('SelectableText matches', (tester) async {
        await tester.pumpWidget(treeSelectableText);
        spotText('foo')
            .existsOnce()
            .hasTextWhere((it) => it.equals('foo'))
            .hasMaxLinesWhere((it) => it.isNull())
            .hasFontColor(Colors.red)
            .hasFontSize(14)
            .hasFontStyleWhere((it) => it.isNull());
      });

      testWidgets('SelectableText exact', (tester) async {
        await tester.pumpWidget(treeSelectableText);
        spotText('foo', whole: true).existsOnce();
        spotText('oo', whole: true).doesNotExist();
      });

      testWidgets('SelectableText RegEx', (tester) async {
        await tester.pumpWidget(treeSelectableText);

        spotText(RegExp('f.*o')).existsOnce();
        spotText(RegExp('f.*o')).existsOnce().hasMaxLines(null);
      });

      testWidgets('snapshot', (tester) async {
        await tester.pumpWidget(treeSelectableText);
        final foundSnapshot = spotText('foo').snapshot();
        expect(foundSnapshot.discovered, isA<List<WidgetTreeNode>>());
        expect(foundSnapshot.discovered, hasLength(1));
        expect(foundSnapshot.element, isA<Element>());
        expect(foundSnapshot.widget, isA<AnyText>());
        expect(foundSnapshot.discoveredElement, isA<Element>());

        final notFound = spotText('bar').snapshot();
        expect(notFound.discovered, hasLength(0));
        expect(notFound.discovered, isEmpty);
        expect(notFound.widget, isNull);
        expect(notFound.element, isNull);
        expect(notFound.discoveredElement, isNull);
      });
    });
  });

  group('text editability', () {
    testWidgets('whereIsEditable keeps editable text inputs', (tester) async {
      await tester.pumpWidget(
        _stage(
          children: [
            TextFormField(initialValue: 'username'),
            Text('username'),
          ],
        ),
      );

      spotText('username').existsExactlyNTimes(2);
      spotText('username').whereIsEditable().existsOnce();
      spotText('username').whereIsNotEditable().existsOnce();
    });

    testWidgets('whereIsEditable rejects read-only text inputs', (
      tester,
    ) async {
      await tester.pumpWidget(
        _stage(
          children: [TextFormField(initialValue: 'username', readOnly: true)],
        ),
      );

      spotText('username').whereIsEditable().doesNotExist();
      spotText('username').whereIsNotEditable().existsOnce();
    });

    testWidgets('whereIsEditable rejects disabled text inputs', (tester) async {
      await tester.pumpWidget(
        _stage(
          children: [TextFormField(initialValue: 'username', enabled: false)],
        ),
      );

      spotText('username').whereIsEditable().doesNotExist();
      spotText('username').whereIsNotEditable().existsOnce();
    });

    testWidgets('whereIsNotEditable keeps non-input text', (tester) async {
      await tester.pumpWidget(
        _stage(
          children: [
            Text('username'),
            SelectableText('username'),
            RichText(
              text: TextSpan(text: 'username', style: testTextStyle),
            ),
          ],
        ),
      );

      spotText('username').whereIsEditable().doesNotExist();
      spotText('username').whereIsNotEditable().existsExactlyNTimes(3);
    });
  });

  group('spotTextWhere', () {
    testWidgets('SelectableText equals', (tester) async {
      await tester.pumpWidget(treeSelectableText);

      spotTextWhere((it) => it.equals('foo')).existsOnce();
      spotTextWhere((it) => it.equals('oo')).doesNotExist();
    });

    testWidgets('SelectableText startsWith', (tester) async {
      await tester.pumpWidget(treeSelectableText);

      spotTextWhere((it) => it.startsWith('fo')).existsOnce();
      spotTextWhere((it) => it.startsWith('oo')).doesNotExist();
    });
  });

  group('deprecated', () {
    group('SelectableText', () {
      testWidgets('spotText finds SelectableText', (tester) async {
        await tester.pumpWidget(treeSelectableText);

        spotText('foo').existsOnce();
        spotText('foo').existsOnce().hasMaxLines(null);
      });
    });
  });
}

Widget _stage({required List<Widget> children}) {
  return MaterialApp(
    home: Scaffold(
      body: DefaultTextStyle(
        style: testTextStyle,
        child: Column(children: children),
      ),
    ),
  );
}

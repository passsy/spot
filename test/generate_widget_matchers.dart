// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables

import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';

void main() {
  _generateWidget<Text>(
    builder: () => Text(''),
    propNameOverrides: {'data': 'text'},
  );
  _generateWidget<EditableText>(
    builder: () => EditableText(
      controller: TextEditingController(),
      focusNode: FocusNode(),
      style: TextStyle(),
      cursorColor: Colors.black,
      backgroundCursorColor: Colors.black,
    ),
  );
  _generateWidget<Container>(
    builder: () => Container(),
    propNameOverrides: {'fg': 'foreground', 'bg': 'background'},
  );
  _generateWidget<Row>(builder: () => Row());
  _generateWidget<Wrap>(
    builder: () => Wrap(),
    imports:
        "import 'package:flutter/rendering.dart';\n"
        "import 'package:flutter/widgets.dart';",
  );
  _generateWidget<SizedBox>(
    builder: () => _child,
    imports:
        "import 'package:flutter/rendering.dart';\n"
        "import 'package:flutter/widgets.dart';",
  );
  _generateWidget<Align>(
    builder: () => Align(),
    imports:
        "import 'package:flutter/rendering.dart';\n"
        "import 'package:flutter/widgets.dart';",
  );
  _generateWidget<SafeArea>(builder: () => SafeArea(child: _child));
  _generateWidget<Opacity>(
    builder: () => Opacity(opacity: 0),
    imports:
        "import 'package:flutter/rendering.dart';\n"
        "import 'package:flutter/widgets.dart';",
  );
  _generateWidget<Column>(
    builder: () => Column(),
    imports:
        "import 'package:flutter/rendering.dart';\n"
        "import 'package:flutter/widgets.dart';",
  );
  _generateWidget<Row>(
    builder: () => Row(),
    imports:
        "import 'package:flutter/rendering.dart';\n"
        "import 'package:flutter/widgets.dart';",
  );
  _generateWidget<Icon>(builder: () => Icon(Icons.add));
  _generateWidget<ConstrainedBox>(
    builder: () => ConstrainedBox(constraints: BoxConstraints.tightFor()),
    imports:
        "import 'package:flutter/rendering.dart';\n"
        "import 'package:flutter/widgets.dart';",
  );
  _generateWidget<WidgetsApp>(builder: () => _partOfMaterialApp);
  _generateWidget<Navigator>(builder: () => _partOfMaterialApp);
  _generateWidget<Image>(
    builder: () => Image.file(File('')),
    propNameOverrides: {
      'this.excludeFromSemantics': 'excludeFromSemantics',
      'thisExcludeFromSemantics': 'excludeFromSemantics',
    },
  );
  _generateWidget<Form>(builder: () => Form(child: _child));
  _generateWidget<FormField<String>>(
    builder: () => FormField<String>(builder: (_) => _child),
  );
  _generateWidget<Semantics>(
    builder: () => Semantics(),
    imports:
        "import 'package:flutter/widgets.dart';\n"
        "import 'package:flutter/rendering.dart';\n",
  );

  _generateWidget<GridView>(
    builder: () => GridView.count(crossAxisCount: 1),
    imports:
        "import 'package:flutter/rendering.dart';\n"
        "import 'package:flutter/widgets.dart';",
  );
  // UnionTypes
  _generateWidget<AnyText>(
    builder: () => AnyText.fromRichText(
      RichText(
        text: const TextSpan(text: 'Hello', style: TextStyle()),
      ),
    ),
    filter: (node) {
      if (node.name == 'renderObject') return false;
      return true;
    },
  );

  test('format at the end', () {
    final generatedFiles = Directory('lib/src/widgets').listSync();
    Process.runSync('dart', ['format', ...generatedFiles.map((e) => e.path)]);
  });
}

void _generateWidget<W extends Widget>({
  required Widget Function() builder,
  Map<String, String> propNameOverrides = const {},
  String? imports,
  bool Function(DiagnosticsNode node)? filter,
}) {
  String name = W.toString();
  if (name.contains('<')) {
    name = name.substring(0, name.indexOf('<'));
  }
  return testWidgets(name, (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Material(child: Center(child: builder())),
      ),
    );
    spot<W>().writeMatchersToFile(
      path: 'lib/src/widgets/${name.toLowerCase()}.g.dart',
      propNameOverrides: propNameOverrides,
      imports: imports,
      filter: filter,
    );
  });
}

const _partOfMaterialApp = SizedBox();
const _child = SizedBox();

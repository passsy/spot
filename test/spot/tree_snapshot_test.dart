// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables

import 'dart:convert';

// material_ui requires Flutter 3.47, spot still supports Flutter 3.22
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot/src/spot/tree_snapshot.dart';
import 'package:spot/src/spot/widget_location.dart';

void main() {
  group('toStringDeepLater', () {
    testWidgets('renders the same text as toStringDeep', (tester) async {
      await tester.pumpWidget(_App(controller: TextEditingController()));
      final snapshot = createWidgetTreeSnapshot();

      final later = snapshot.toStringDeepLater();

      expect(later(), snapshot.toStringDeep());
    });

    testWidgets('shows the frame it was captured in', (tester) async {
      final controller = TextEditingController(text: 'before');
      await tester.pumpWidget(_App(controller: controller));
      final snapshot = createWidgetTreeSnapshot();
      final textBefore = snapshot.toStringDeep();
      final later = snapshot.toStringDeepLater();

      controller.text = 'after';
      await tester.pumpWidget(_App(controller: controller, wide: true));

      expect(later(), textBefore);
      expect(createWidgetTreeSnapshot().toStringDeep(), isNot(textBefore));
    });

    testWidgets('renders the text only once', (tester) async {
      await tester.pumpWidget(_App(controller: TextEditingController()));
      final later = createWidgetTreeSnapshot().toStringDeepLater();

      expect(identical(later(), later()), isTrue);
    });
  });

  group('toStructuredDataLater', () {
    testWidgets('assembles what the tree read eagerly would be', (
      tester,
    ) async {
      await tester.pumpWidget(_App(controller: TextEditingController()));
      final capture = _captureBoundary();
      final snapshot = createWidgetTreeSnapshot();
      final expected = _eagerStructuredData(
        snapshot,
        captureRenderObject: capture,
        capturePaintBounds: capture.paintBounds,
      );

      final later = snapshot.toStructuredDataLater(
        captureRenderObject: capture,
        capturePaintBounds: capture.paintBounds,
      );

      expect(_json(later()), _json(expected));
      final eager = snapshot.toStructuredData(
        captureRenderObject: capture,
        capturePaintBounds: capture.paintBounds,
      );
      expect(_json(eager), _json(expected));
    });

    testWidgets('has no bounds without a capture', (tester) async {
      await tester.pumpWidget(_App(controller: TextEditingController()));
      final snapshot = createWidgetTreeSnapshot();

      final data = snapshot.toStructuredDataLater()();

      expect(_json(data), _json(_eagerStructuredData(snapshot)));
      expect(data['captureWidth'], isNull);
    });

    testWidgets('shows the frame it was captured in', (tester) async {
      final controller = TextEditingController(text: 'before');
      await tester.pumpWidget(_App(controller: controller));
      final capture = _captureBoundary();
      final snapshot = createWidgetTreeSnapshot();
      final expected = _eagerStructuredData(
        snapshot,
        captureRenderObject: capture,
        capturePaintBounds: capture.paintBounds,
      );
      final later = snapshot.toStructuredDataLater(
        captureRenderObject: capture,
        capturePaintBounds: capture.paintBounds,
      );

      controller.text = 'after';
      await tester.pumpWidget(_App(controller: controller, wide: true));

      expect(_json(later()), _json(expected));
      final live = _eagerStructuredData(
        createWidgetTreeSnapshot(),
        captureRenderObject: capture,
        capturePaintBounds: capture.paintBounds,
      );
      expect(_json(live), isNot(_json(expected)));
    });
  });

  testWidgets('allElements are returned depth-first', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        // 5
        child: Row(
          children: [
            // 6
            Center(
              child: SizedBox(), // 7
            ),
            Align(), // 8
          ],
        ),
      ),
    );
    final tree = currentWidgetTreeSnapshot();
    final widgets = tree.allElements;
    expect(widgets, isNotEmpty);
    final center = widgets.firstWhere(
      (element) => element.widget.runtimeType == Center,
    );
    final indexOfCenter = widgets.indexOf(center);
    final align = widgets.firstWhere(
      (element) => element.widget.runtimeType == Align,
    );
    final indexOfAlign = widgets.indexOf(align);
    final sizedBox = widgets.firstWhere(
      (element) => element.widget.runtimeType == SizedBox,
    );
    final indexOfSizedBox = widgets.indexOf(sizedBox);

    expect(center.depth, align.depth);
    expect(sizedBox.depth, greaterThan(center.depth));
    expect(sizedBox.depth, greaterThan(align.depth));

    expect(indexOfCenter, lessThan(indexOfAlign));
    expect(indexOfCenter, lessThan(indexOfSizedBox));
    expect(indexOfAlign, greaterThan(indexOfSizedBox));
  });

  testWidgets('allElements matches flutter order', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            Center(child: SizedBox()),
            Align(),
          ],
        ),
      ),
    );
    final tree = currentWidgetTreeSnapshot();
    final widgets = tree.allElements;
    final flutterOrderWidgets = collectAllElementsFrom(
      tree.origin.element,
      skipOffstage: true,
    ).toList();

    expect(widgets, flutterOrderWidgets);
  });

  testWidgets('snapshot visits onstage children once for a wide parent', (
    tester,
  ) async {
    final keys = List.generate(32, ValueKey.new);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: _CountingRow(
          children: [for (final key in keys) SizedBox(key: key)],
        ),
      ),
    );
    final row = tester.element<_CountingRowElement>(find.byType(_CountingRow));
    row.onstageVisits = 0;

    final snapshot = createWidgetTreeSnapshot();
    final node = snapshot.allNodes.singleWhere((node) => node.element == row);

    expect(node.children.map((child) => child.element.widget.key), keys);
    expect(row.onstageVisits, 1);
  });

  testWidgets('captured nodes reject children after traversal is cached', (
    tester,
  ) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(children: [SizedBox()]),
      ),
    );
    final result = spot<Row>().snapshot();
    final row = result.discovered.single;
    final leaf = row.children.single;
    final traversal = result.scope.allNodes;
    expect(traversal, containsAll([row, leaf]));

    for (final node in [row, leaf]) {
      final children = node.children;
      final added = WidgetTreeNode(
        element: leaf.element,
        parent: node,
        isOffstage: false,
      );

      expect(() => node.addChild(added), throwsStateError);
      expect(node.children, same(children));
      expect(result.scope.allNodes, same(traversal));
    }

    final manual = WidgetTreeNode(
      element: row.element,
      parent: null,
      isOffstage: false,
    );
    final child = WidgetTreeNode(
      element: leaf.element,
      parent: manual,
      isOffstage: false,
    );
    manual.addChild(child);
    expect(manual.children, [child]);
    expect(() => manual.children.clear(), throwsUnsupportedError);
  });

  testWidgets('scopes', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            Center(child: SizedBox()),
            Align(),
          ],
        ),
      ),
    );
    final tree = currentWidgetTreeSnapshot();
    final items = tree.allNodes;
    final row = items.firstWhere(
      (node) => node.element.widget.runtimeType == Row,
    );

    final center = items.firstWhere(
      (node) => node.element.widget.runtimeType == Center,
    );

    final one = tree.scope(row);
    final two = one.scope(center);

    final scopes = two.scopes;
    expect(scopes.length, 2);
    expect(scopes[1], tree);
    expect(scopes[0], one);
  });

  testWidgets('invalidate', (tester) async {
    await tester.pumpWidget(Center());
    final tree = currentWidgetTreeSnapshot();
    expect(tree.isFromThisFrame, isTrue);
    await tester.pumpWidget(Center());
    expect(tree.isFromThisFrame, isFalse);
  });
}

class _CountingRow extends Row {
  const _CountingRow({required super.children});

  @override
  _CountingRowElement createElement() => _CountingRowElement(this);
}

class _CountingRowElement extends MultiChildRenderObjectElement {
  _CountingRowElement(_CountingRow super.widget);

  int onstageVisits = 0;

  @override
  void debugVisitOnstageChildren(ElementVisitor visitor) {
    onstageVisits++;
    super.debugVisitOnstageChildren(visitor);
  }
}

/// Compares as text, the trees are nested deeper than [equals] descends.
String _json(Map<String, dynamic> data) => jsonEncode(data);

/// The repaint boundary inside the app, which leaves some render objects
/// outside of the capture.
RenderObject _captureBoundary() {
  return spotKey(const ValueKey('capture')).snapshotRenderObject();
}

/// What `toStructuredData` returned when it read the whole tree right away.
Map<String, dynamic> _eagerStructuredData(
  WidgetTreeSnapshot snapshot, {
  RenderObject? captureRenderObject,
  Rect? capturePaintBounds,
}) {
  var nextId = 0;

  List<Map<String, String>> describe(Iterable<DiagnosticsNode> properties) {
    return properties.where((it) => it.name != null).map((it) {
      return {'name': it.name!, 'value': it.toDescription()};
    }).toList();
  }

  Map<String, double>? boundsOf(RenderObject? renderObject) {
    if (renderObject is! RenderBox ||
        captureRenderObject == null ||
        capturePaintBounds == null) {
      return null;
    }
    RenderObject? ancestor = renderObject;
    while (ancestor != null && !identical(ancestor, captureRenderObject)) {
      ancestor = ancestor.parent;
    }
    if (ancestor == null) {
      return null;
    }
    final transform = renderObject.getTransformTo(captureRenderObject);
    final rect = MatrixUtils.transformRect(
      transform,
      Offset.zero & renderObject.size,
    ).shift(-capturePaintBounds.topLeft);
    return {
      'x': rect.left,
      'y': rect.top,
      'width': rect.width,
      'height': rect.height,
    };
  }

  Map<String, dynamic> serialize(WidgetTreeNode node) {
    final renderObject = node.renderObject;
    final widget = node.widget;
    List<Map<String, String>> renderProperties = const [];
    if (renderObject != null) {
      renderProperties = describe(
        renderObject.toDiagnosticsNode().getProperties(),
      );
    }
    return {
      'id': (nextId++).toString(),
      'name': widget.runtimeType.toString(),
      'description': widget.toStringShort(),
      'elementType': node.element.runtimeType.toString(),
      'renderObjectType': renderObject?.runtimeType.toString(),
      'isUserCode': node.element.debugWidgetLocation?.isUserCode,
      'offstage': node.isOffstage,
      'bounds': boundsOf(renderObject),
      'widgetProperties': describe(widget.toDiagnosticsNode().getProperties()),
      'renderProperties': renderProperties,
      'children': node.children.map(serialize).toList(),
    };
  }

  return {
    'captureWidth': capturePaintBounds?.width,
    'captureHeight': capturePaintBounds?.height,
    'root': serialize(snapshot.origin),
  };
}

/// An app with transforms, scrolling, an offstage route and a text field, so
/// the tree has offstage parts, nested transforms and mutable state.
class _App extends StatelessWidget {
  const _App({required this.controller, this.wide = false});

  final TextEditingController controller;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      routes: {'/': (_) => const Text('offstage route')},
      onGenerateInitialRoutes: (name) {
        return [
          MaterialPageRoute(builder: (_) => const Text('first route')),
          MaterialPageRoute(
            builder: (_) {
              return Scaffold(
                appBar: AppBar(title: const Text('Title')),
                body: Padding(
                  padding: const EdgeInsets.all(12),
                  child: RepaintBoundary(
                    key: const ValueKey('capture'),
                    child: ListView(
                      children: [
                        Transform.translate(
                          offset: const Offset(5, 7),
                          child: Transform.scale(
                            scale: 0.5,
                            child: SizedBox(
                              width: wide ? 300 : 100,
                              height: 40,
                              child: const ColoredBox(color: Colors.red),
                            ),
                          ),
                        ),
                        TextField(controller: controller),
                        for (var i = 0; i < 5; i++) ListTile(title: Text('$i')),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ];
      },
    );
  }
}

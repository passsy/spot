// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart'
    show SelectorToSnapshot, WidgetSnapshotShorthands, spot;
import 'package:spot/src/spot/tree_snapshot.dart';

void main() {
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

  group('boundsInCapture', () {
    testWidgets('places every render box where its own transform does', (
      tester,
    ) async {
      await tester.pumpWidget(_TransformedApp());
      final tree = currentWidgetTreeSnapshot();
      final capture = tree.origin.renderObject!;

      final bounds = tree.boundsInCapture(
        captureRenderObject: capture,
        capturePaintBounds: capture.paintBounds,
      );

      final boxes = _nodesOf(
        tree,
      ).map((node) => node.renderObject).whereType<RenderBox>().toSet();
      expect(boxes.length, greaterThan(10));
      for (final box in boxes) {
        final expected = MatrixUtils.transformRect(
          box.getTransformTo(capture),
          Offset.zero & box.size,
        ).shift(-capture.paintBounds.topLeft);
        expect(bounds[box], expected, reason: '$box');
      }
    });

    testWidgets('measures from the captured repaint boundary', (tester) async {
      await tester.pumpWidget(_TransformedApp());
      final tree = currentWidgetTreeSnapshot();
      final capture = tester.renderObject(find.byKey(_captureKey));
      final inside = tester.renderObject(find.text('inside'));
      final outside = tester.renderObject(find.text('outside'));

      final bounds = tree.boundsInCapture(
        captureRenderObject: capture,
        capturePaintBounds: capture.paintBounds,
      );

      // Its own coordinate space, so neither the scale above it nor where the
      // list scrolled it to shows.
      expect(bounds[capture], Offset.zero & const Size(50, 25));
      expect(bounds[inside], const Offset(10, 10) & const Size(30, 5));
      expect(bounds[outside], isNull);
    });

    testWidgets('skips what was never laid out', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Overlay(
            initialEntries: [
              // Kept alive below an opaque entry, so it is built but not laid
              // out. A FittedBox needs its size to say where its child is.
              OverlayEntry(
                maintainState: true,
                builder: (_) => FittedBox(child: Text('hidden')),
              ),
              OverlayEntry(opaque: true, builder: (_) => Text('visible')),
            ],
          ),
        ),
      );
      final tree = currentWidgetTreeSnapshot();
      final capture = tree.origin.renderObject!;
      final hidden = tester.renderObject(
        find.text('hidden', skipOffstage: false),
      );
      final visible = tester.renderObject(find.text('visible'));

      final bounds = tree.boundsInCapture(
        captureRenderObject: capture,
        capturePaintBounds: capture.paintBounds,
      );

      expect(bounds[visible], isNotNull);
      expect(bounds[hidden], isNull);
    });
  });

  group('render objects in structured data', () {
    testWidgets('what was read in a frame outlives the frame', (tester) async {
      Widget app({required double width}) {
        return Center(
          child: SizedBox(width: width, height: 40, child: Placeholder()),
        );
      }

      await tester.pumpWidget(app(width: 120));
      final tree = currentWidgetTreeSnapshot();
      final capture = tree.origin.renderObject!;
      final bounds = tree.boundsInCapture(
        captureRenderObject: capture,
        capturePaintBounds: capture.paintBounds,
      );
      final renderProperties = tree.describeRenderObjects();

      // The same render objects, laid out differently.
      await tester.pumpWidget(app(width: 300));

      final data = tree.toStructuredData(
        capturePaintBounds: capture.paintBounds,
        bounds: bounds,
        renderProperties: renderProperties,
      );
      final sizedBox = _structuredNode(data, 'SizedBox');
      final pixelRatio = tester.view.devicePixelRatio;
      expect((sizedBox['bounds'] as Map)['width'], 120 * pixelRatio);
      expect(_renderProperty(sizedBox, 'size'), 'Size(120.0, 40.0)');
    });

    testWidgets('reads the current frame when nothing was read earlier', (
      tester,
    ) async {
      await tester.pumpWidget(_TransformedApp());
      final tree = currentWidgetTreeSnapshot();
      final capture = tree.origin.renderObject!;

      final data = tree.toStructuredData(
        captureRenderObject: capture,
        capturePaintBounds: capture.paintBounds,
      );

      expect(
        data,
        tree.toStructuredData(
          capturePaintBounds: capture.paintBounds,
          bounds: tree.boundsInCapture(
            captureRenderObject: capture,
            capturePaintBounds: capture.paintBounds,
          ),
          renderProperties: tree.describeRenderObjects(),
        ),
      );
      final padding = _structuredNode(data, 'Padding');
      expect(padding['bounds'], isNotNull);
      expect(_renderProperty(padding, 'padding'), 'EdgeInsets.all(10.0)');
    });

    testWidgets('describes a render object once for all widgets showing it', (
      tester,
    ) async {
      await tester.pumpWidget(
        Builder(builder: (_) => Builder(builder: (_) => _CountingBox())),
      );
      final tree = currentWidgetTreeSnapshot();
      final box =
          spot<_CountingBox>().snapshot().discoveredRenderObject
              as _RenderCountingBox;
      box.described = 0;

      final data = tree.toStructuredData();

      expect(box.described, 1);
      final builder = _structuredNode(data, 'Builder');
      expect(_renderProperty(builder, 'counting'), '"yes"');
    });

    testWidgets('names the creator like the render object does', (
      tester,
    ) async {
      await tester.pumpWidget(_TransformedApp());
      final tree = currentWidgetTreeSnapshot();
      final renderProperties = tree.describeRenderObjects();
      // What the live render objects say, which is what 0.23.0 recorded.
      final creators = {
        for (final node in _nodesOf(tree))
          if (node.element is RenderObjectElement)
            node: _liveProperty(node.renderObject!, 'creator'),
      };

      // Built after the tree is gone, from the widgets alone.
      await tester.pumpWidget(SizedBox());
      final data = tree.toStructuredData(
        bounds: const {},
        renderProperties: renderProperties,
      );

      // The chains are cut off after twelve widgets. The render view is the
      // one render object that names no creator.
      expect(creators.values.nonNulls, hasLength(greaterThan(10)));
      expect(creators.values.nonNulls, everyElement(endsWith('\u22EF')));
      expect(creators.values, contains(null));
      final structured = _structuredNodes(
        tree.origin,
        data['root'] as Map<String, dynamic>,
      );
      for (final MapEntry(key: node, value: creator) in creators.entries) {
        expect(
          _renderProperty(structured[node]!, 'creator'),
          creator,
          reason: node.widget.toStringShort(),
        );
      }
    });

    testWidgets(
      'captureRenderBoundsAndSnapshots captures layout and runtime state without debugFillProperties',
      (tester) async {
        final scrollController = ScrollController(initialScrollOffset: 40);
        final opacity = AnimationController(
          vsync: const TestVSync(),
          value: 0.25,
        );
        final textController = TextEditingController(text: 'hello world')
          ..selection = const TextSelection(baseOffset: 0, extentOffset: 5);
        final focusNode = FocusNode();
        addTearDown(() {
          scrollController.dispose();
          opacity.dispose();
          textController.dispose();
          focusNode.dispose();
        });

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              children: [
                Expanded(
                  flex: 2,
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: 30,
                    itemBuilder: (_, index) {
                      return SizedBox(height: 50, child: Text('item $index'));
                    },
                  ),
                ),
                FadeTransition(
                  opacity: opacity,
                  child: SizedBox(width: 80, height: 20, child: _CountingBox()),
                ),
                EditableText(
                  controller: textController,
                  focusNode: focusNode,
                  style: const TextStyle(),
                  cursorColor: const Color(0xFF000000),
                  backgroundCursorColor: const Color(0xFF000000),
                ),
              ],
            ),
          ),
        );

        final box =
            spot<_CountingBox>().snapshot().discoveredRenderObject
                as _RenderCountingBox;
        box.described = 0;

        final tree = currentWidgetTreeSnapshot();
        final capture = tree.origin.renderObject!;
        final captured = tree.captureRenderBoundsAndSnapshots(
          captureRenderObject: capture,
          capturePaintBounds: capture.paintBounds,
        );

        expect(
          box.described,
          0,
          reason: 'Lightweight snapshots must not call debugFillProperties.',
        );
        expect(
          captured.bounds,
          tree.boundsInCapture(
            captureRenderObject: capture,
            capturePaintBounds: capture.paintBounds,
          ),
        );

        // Mutate every live render object before formatting the earlier frame.
        scrollController.jumpTo(180);
        opacity.value = 1.0;
        textController.selection = const TextSelection.collapsed(offset: 2);
        await tester.pump();

        final data = tree.toStructuredData(
          capturePaintBounds: capture.paintBounds,
          bounds: captured.bounds,
          renderSnapshots: captured.snapshots,
        );

        final countingBox = _structuredNode(data, '_CountingBox');
        expect(_renderProperty(countingBox, 'size'), 'Size(80.0, 20.0)');
        expect(
          _renderProperty(countingBox, 'constraints'),
          'BoxConstraints(w=80.0, h=20.0)',
        );
        expect(_renderProperty(countingBox, 'creator'), isNotNull);

        final expanded = _structuredNode(data, 'Expanded');
        expect(_renderProperty(expanded, 'parentData'), contains('flex=2'));
        expect(
          _renderProperty(expanded, 'parentData'),
          contains('fit=FlexFit.tight'),
        );

        final viewport = _structuredNode(data, 'Viewport');
        expect(_renderProperty(viewport, 'offset'), '40.0');

        final sliver = _structuredNode(data, 'SliverList');
        expect(_renderProperty(sliver, 'geometry'), contains('scrollExtent'));
        expect(
          _renderProperty(sliver, 'constraints'),
          contains('SliverConstraints'),
        );

        // Named and formatted like SliverMultiBoxAdaptorParentData itself.
        Iterable<Map<String, dynamic>> allNodes(Map<String, dynamic> node) {
          return [
            node,
            for (final child in node['children'] as List<dynamic>)
              ...allNodes(child as Map<String, dynamic>),
          ];
        }

        final sliverChildren = allNodes(data['root'] as Map<String, dynamic>)
            .map((it) => _renderProperty(it, 'parentData'))
            .whereType<String>()
            .where((it) => it.contains('layoutOffset='));
        expect(sliverChildren, contains(startsWith('index=1; layoutOffset=')));

        final fade = _structuredNode(data, 'FadeTransition');
        expect(_renderProperty(fade, 'opacity'), '0.25');

        final editable = _structuredNode(data, '_Editable');
        expect(
          _renderProperty(editable, 'selection'),
          contains('baseOffset: 0, extentOffset: 5'),
        );

        // RenderView has no creator, matching Flutter's RenderView.
        expect(
          _renderProperty(data['root'] as Map<String, dynamic>, 'creator'),
          isNull,
        );
      },
    );
  });
}

/// Every node of [tree], which `allNodes` only hands out for the current
/// frame.
List<WidgetTreeNode> _nodesOf(WidgetTreeSnapshot tree) {
  final nodes = <WidgetTreeNode>[];
  final stack = <WidgetTreeNode>[tree.origin];
  while (stack.isNotEmpty) {
    final node = stack.removeLast();
    nodes.add(node);
    stack.addAll(node.children);
  }
  return nodes;
}

/// The first widget named [name] in [data], depth-first.
Map<String, dynamic> _structuredNode(Map<String, dynamic> data, String name) {
  final stack = <Map<String, dynamic>>[data['root'] as Map<String, dynamic>];
  while (stack.isNotEmpty) {
    final node = stack.removeLast();
    if (node['name'] == name) {
      return node;
    }
    final children = (node['children'] as List).cast<Map<String, dynamic>>();
    stack.addAll(children.reversed);
  }
  throw StateError('No widget named "$name"');
}

/// What the structured data says about [node] and each node below it.
Map<WidgetTreeNode, Map<String, dynamic>> _structuredNodes(
  WidgetTreeNode node,
  Map<String, dynamic> structured,
) {
  final children = (structured['children'] as List)
      .cast<Map<String, dynamic>>();
  return {
    node: structured,
    for (final (index, child) in node.children.indexed)
      ..._structuredNodes(child, children[index]),
  };
}

/// What [renderObject] says [name] is right now.
String? _liveProperty(RenderObject renderObject, String name) {
  final properties = renderObject.toDiagnosticsNode().getProperties();
  return properties.where((it) => it.name == name).firstOrNull?.toDescription();
}

String? _renderProperty(Map<String, dynamic> node, String name) {
  final properties = (node['renderProperties'] as List)
      .cast<Map<String, String>>();
  return properties.where((it) => it['name'] == name).firstOrNull?['value'];
}

const _captureKey = ValueKey('capture');

/// Transforms, a scrolled list and a repaint boundary, which all move where a
/// render box ends up on screen.
class _TransformedApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 200,
          height: 300,
          child: SingleChildScrollView(
            controller: ScrollController(initialScrollOffset: 30),
            child: Column(
              children: [
                SizedBox(height: 100, child: Text('outside')),
                Transform.scale(
                  scale: 2,
                  alignment: Alignment.topLeft,
                  child: RepaintBoundary(
                    key: _captureKey,
                    child: Padding(
                      padding: EdgeInsets.all(10),
                      child: SizedBox(
                        width: 30,
                        height: 5,
                        child: Text('inside'),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 400),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CountingBox extends LeafRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderCountingBox();
}

class _RenderCountingBox extends RenderBox {
  int described = 0;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.smallest;

  @override
  void performLayout() {
    size = constraints.smallest;
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    described++;
    properties.add(StringProperty('counting', 'yes'));
  }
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

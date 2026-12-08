import 'dart:developer' as developer;

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/src/flutter/frame_clock.dart';
import 'package:spot/src/spot/diagnostic_props.dart';
import 'package:spot/src/spot/frozen_diagnostics.dart';
import 'package:spot/src/spot/query_stats.dart';
import 'package:spot/src/spot/widget_location.dart';

/// caching the tree for the current frame
WidgetTreeSnapshot? _cachedTree;

/// Creates a snapshot of the currently pumped widget via [WidgetTester.pumpWidget].
///
/// This snapshot is only made once per frame and cached for further use.
WidgetTreeSnapshot currentWidgetTreeSnapshot() {
  if (_cachedTree != null && _cachedTree!.isFromThisFrame) {
    return _cachedTree!;
  }

  return _cachedTree = createWidgetTreeSnapshot();
}

/// Creates a new snapshot of the widget tree. Might be useful for testing and
/// can be called repeatedly within the same frame
@visibleForTesting
WidgetTreeSnapshot createWidgetTreeSnapshot() {
  // ignore: deprecated_member_use
  final rootElement = WidgetsBinding.instance.renderViewElement!;

  WidgetTreeNode buildTreeNode(
    Element element, {
    WidgetTreeNode? parent,
    bool isParentOffstage = false,
  }) {
    final node = WidgetTreeNode._captured(
      element: element,
      parent: parent,
      isOffstage: isParentOffstage,
    );

    // children contains onstage and offstage children
    final children = <Element>[];
    element.visitChildren(children.add);
    if (children.isEmpty) {
      return node;
    }

    // Once a part of the widget tree is offstage, all children are offstage, too.
    // There is now way a child might become onstage again
    final onstage = isParentOffstage ? null : <Element>{};
    if (onstage != null) {
      element.debugVisitOnstageChildren(onstage.add);
    }

    // Built in one go, because adding children one by one copies the list
    // each time, and the tree is snapshotted for every assertion.
    node._children = List.unmodifiable([
      for (final child in children)
        buildTreeNode(
          child,
          parent: node,
          isParentOffstage: onstage == null || !onstage.contains(child),
        ),
    ]);
    return node;
  }

  // TODO replace recursion with iteration to prevent stack overflow for giant widget trees
  final origin = buildTreeNode(rootElement);

  return WidgetTreeSnapshot(origin: origin, timestamp: clock.now());
}

/// A node in [WidgetTreeSnapshot] holding a single [element] and knows about
/// parent and children.
class WidgetTreeNode {
  /// The actual element in the element tree holding the widget of type `W`.
  final Element element;

  /// The widget captured while [element] was still mounted.
  ///
  /// Reading `element.widget` after a test tears down its widget tree throws.
  /// Offline timeline serialization can happen during that teardown, so keep
  /// the value that belonged to this snapshot.
  final Widget widget;

  /// The render object captured with this node.
  final RenderObject? renderObject;

  final bool _isCaptured;

  List<WidgetTreeNode> _children = const [];

  /// Gets the list of child nodes of this widget tree node.
  ///
  /// It provides access to the children of this node, allowing traversal of
  /// the widget tree.
  List<WidgetTreeNode> get children => _children;

  /// Adds a child node to this widget tree node.
  ///
  /// This method updates the list of children by adding [child]. The list of
  /// children remains unmodifiable to external modifications.
  /// Throws a [StateError] when called on a captured snapshot node.
  void addChild(WidgetTreeNode child) {
    if (_isCaptured) {
      throw StateError('Cannot add a child to a captured snapshot node.');
    }
    _children = List.unmodifiable([..._children, child]);
  }

  /// The parent widget tree node of this node.
  ///
  /// This is a nullable reference to the parent node. It's `null` for the root
  /// node of the tree.
  final WidgetTreeNode? parent;

  /// Whether the widget is offstage or onstage
  final bool isOffstage;

  /// Creates a node for manual assembly with [addChild].
  WidgetTreeNode({
    required this.element,
    required this.parent,
    required this.isOffstage,
  }) : widget = element.widget,
       renderObject = element.renderObject,
       _isCaptured = false;

  WidgetTreeNode._captured({
    required this.element,
    required this.parent,
    required this.isOffstage,
  }) : widget = element.widget,
       renderObject = element.renderObject,
       _isCaptured = true;

  @override
  String toString() {
    return 'snapshot: ${widget.toStringShallow()}';
  }
}

/// A complete snapshot of the widget tree at point [timestamp] to be used for
/// further analysis.
///
/// This tree is a tree of [WidgetTreeNode]s, which are wrappers around [Element]
/// with additional information about the widget.
class WidgetTreeSnapshot extends ScopedWidgetTreeSnapshot {
  /// Represents the precise point in time at which the state of
  /// the widget tree was recorded.
  final DateTime timestamp;

  /// Query results cached for the lifetime of this tree snapshot.
  final WidgetTreeQueryCache queryCache = WidgetTreeQueryCache();

  /// Creates a snapshot of the widget tree at the given [timestamp].
  ///
  /// The snapshot is initialized with the `origin` of the current widget scope
  /// and the specified [timestamp]. It records the current frame so that it
  /// reports itself as outdated once the next frame is pumped.
  ///
  /// The snapshot captures the state of the widget tree at the exact moment of
  /// its creation, allowing for analysis of the tree state at that specific
  /// point in time.
  ///
  /// - [origin]: The origin widget of this snapshot.
  /// - [timestamp]: The time at which the snapshot was taken.
  WidgetTreeSnapshot({required super.origin, required this.timestamp})
    : _frameNumber = FrameClock.frameNumberInProcess,
      super(parentScope: null);

  /// The frame this snapshot was taken in.
  ///
  /// A snapshot is only valid until the next frame is pumped, and comparing
  /// against [FrameClock.frameNumberInProcess] says so without this snapshot
  /// having to register a frame callback of its own.
  final int _frameNumber;

  @override
  bool get isFromThisFrame => _frameNumber == FrameClock.frameNumberInProcess;

  @override
  String toString() {
    return 'WidgetTreeSnapshot{timestamp: $timestamp, origin: $origin}';
  }

  /// Creates a JSON-compatible tree for offline inspection.
  ///
  /// When screenshot geometry is supplied, render-box bounds are translated
  /// into the captured repaint boundary's coordinate space. Nodes outside the
  /// captured repaint boundary remain inspectable but have no bounds.
  Map<String, dynamic> toStructuredData({
    RenderObject? captureRenderObject,
    Rect? capturePaintBounds,
  }) {
    return toStructuredDataLater(
      captureRenderObject: captureRenderObject,
      capturePaintBounds: capturePaintBounds,
    )();
  }

  /// [toStructuredData], read now and assembled when the returned function is
  /// first called.
  ///
  /// Only what the next frame can change is read right away: the properties
  /// and bounds of render objects, and the properties of widgets, which may
  /// describe a mutable controller. Everything else, the widget's location
  /// included, comes from the captured widgets and is put together only when
  /// a report is written.
  ///
  /// The properties are read once per snapshot and shared by every capture
  /// asked for, while the bounds depend on [captureRenderObject] and are read
  /// for each.
  Map<String, dynamic> Function() toStructuredDataLater({
    RenderObject? captureRenderObject,
    Rect? capturePaintBounds,
  }) {
    final captured = _capturedNodes ??= _captureNodes();
    Map<RenderObject, Rect?> bounds = const {};
    if (captureRenderObject != null && capturePaintBounds != null) {
      bounds = _boundsInCapture(
        captured,
        captureRenderObject: captureRenderObject,
        capturePaintBounds: capturePaintBounds,
      );
    }

    Map<String, dynamic> assemble() {
      var nextId = 0;

      Map<String, dynamic> serialize(WidgetTreeNode node) {
        final capture = captured[nextId];
        assert(identical(capture.node, node));
        final renderObject = node.renderObject;
        final nodeBounds = renderObject == null ? null : bounds[renderObject];
        final widget = node.widget;

        return {
          'id': (nextId++).toString(),
          'name': widget.runtimeType.toString(),
          'description': widget.toStringShort(),
          'elementType': node.element.runtimeType.toString(),
          'renderObjectType': renderObject?.runtimeType.toString(),
          'isUserCode': widget.debugWidgetLocation?.isUserCode,
          'offstage': node.isOffstage,
          'bounds': nodeBounds == null
              ? null
              : {
                  'x': nodeBounds.left,
                  'y': nodeBounds.top,
                  'width': nodeBounds.width,
                  'height': nodeBounds.height,
                },
          'widgetProperties': capture.widgetProperties,
          'renderProperties': capture.renderProperties,
          'children': node.children.map(serialize).toList(growable: false),
        };
      }

      return {
        'captureWidth': capturePaintBounds?.width,
        'captureHeight': capturePaintBounds?.height,
        'root': serialize(origin),
      };
    }

    Map<String, dynamic>? data;
    return () => data ??= assemble();
  }

  /// What [toStructuredDataLater] reads of each node, in depth-first order.
  ///
  /// Every element above a render object reports that same render object,
  /// a dozen of them for a typical widget, so its properties are read once and
  /// shared.
  List<_CapturedNode>? _capturedNodes;

  List<_CapturedNode> _captureNodes() {
    final renderProperties =
        Map<RenderObject, List<Map<String, String>>>.identity();
    final nodes = <_CapturedNode>[];
    void capture(WidgetTreeNode node) {
      final renderObject = node.renderObject;
      List<Map<String, String>> nodeRenderProperties = const [];
      if (renderObject != null) {
        nodeRenderProperties = renderProperties.putIfAbsent(
          renderObject,
          () => _renderPropertiesOf(renderObject),
        );
      }
      nodes.add(
        _CapturedNode(
          node: node,
          widgetProperties: _widgetPropertiesOf(node.widget),
          renderProperties: nodeRenderProperties,
        ),
      );
      for (final child in node.children) {
        capture(child);
      }
    }

    capture(origin);
    return nodes;
  }
}

/// What a node of a [WidgetTreeSnapshot] looked like when it was captured.
class _CapturedNode {
  _CapturedNode({
    required this.node,
    required this.widgetProperties,
    required this.renderProperties,
  });

  final WidgetTreeNode node;
  final List<Map<String, String>> widgetProperties;
  final List<Map<String, String>> renderProperties;
}

/// The bounds of each render box of [nodes] inside [captureRenderObject],
/// relative to [capturePaintBounds].
///
/// Render objects outside the capture, detached or without a size have none.
///
/// The transforms are built top down, each from the one of its parent, which
/// multiplies the same matrices in the same order as
/// [RenderObject.getTransformTo] without walking up to the capture for every
/// render object.
Map<RenderObject, Rect?> _boundsInCapture(
  List<_CapturedNode> nodes, {
  required RenderObject captureRenderObject,
  required Rect capturePaintBounds,
}) {
  final transforms = Map<RenderObject, Matrix4?>.identity();
  Matrix4? transformToCapture(RenderObject renderObject) {
    if (identical(renderObject, captureRenderObject)) {
      return Matrix4.identity();
    }
    if (transforms.containsKey(renderObject)) {
      return transforms[renderObject];
    }
    final parent = renderObject.parent;
    final parentTransform = parent == null ? null : transformToCapture(parent);
    final Matrix4? transform;
    if (parentTransform == null) {
      transform = null;
    } else {
      transform = parentTransform.clone();
      parent!.applyPaintTransform(renderObject, transform);
    }
    return transforms[renderObject] = transform;
  }

  final bounds = Map<RenderObject, Rect?>.identity();
  for (final captured in nodes) {
    final renderObject = captured.node.renderObject;
    if (renderObject is! RenderBox || bounds.containsKey(renderObject)) {
      continue;
    }
    if (!renderObject.attached || !renderObject.hasSize) {
      bounds[renderObject] = null;
      continue;
    }
    final transform = transformToCapture(renderObject);
    if (transform == null) {
      bounds[renderObject] = null;
      continue;
    }
    final rect = MatrixUtils.transformRect(
      transform,
      Offset.zero & renderObject.size,
    );
    bounds[renderObject] = rect.shift(-capturePaintBounds.topLeft);
  }
  return bounds;
}

/// The properties of [widget], read through the cache every other caller uses.
///
/// A snapshot walks the whole tree, so filling properties here again would
/// undo the caching for every widget the test goes on to inspect.
List<Map<String, String>> _widgetPropertiesOf(Widget widget) {
  return _describe(() => diagnosticPropsOf(widget));
}

/// The properties of [renderObject], filled every time they are asked for.
///
/// A render object is mutable, so unlike a widget it cannot cache what it
/// filled in for a snapshot taken earlier.
List<Map<String, String>> _renderPropertiesOf(RenderObject renderObject) {
  return _describe(() => renderObject.toDiagnosticsNode().getProperties());
}

List<Map<String, String>> _describe(
  Iterable<DiagnosticsNode> Function() properties,
) {
  try {
    return properties()
        .where((property) => property.name != null)
        .map(
          (property) => {
            'name': property.name!,
            'value': property.toDescription(),
          },
        )
        .toList(growable: false);
  } catch (error, stackTrace) {
    developer.log(
      'Could not serialize diagnostic properties',
      name: 'spot.widget_tree',
      error: error,
      stackTrace: stackTrace,
    );
    return const [];
  }
}

/// Selector query results cached for one [WidgetTreeSnapshot].
class WidgetTreeQueryCache {
  /// Intermediate stage-prefix results by structural stage-prefix cache key.
  final Map<Object, CachedQueryStageResult> stageResultsByPrefix = {};
}

/// Cached result of applying one selector stage.
class CachedQueryStageResult {
  /// Creates a cached stage result.
  const CachedQueryStageResult({
    required this.candidates,
    required this.savedChecks,
  });

  /// Candidates after this stage was applied.
  final List<WidgetTreeNode> candidates;

  /// [QueryStats.totalChecks] avoided when this result is reused.
  final int savedChecks;
}

/// A snapshot representing a specific subtree within a [WidgetTreeSnapshot].
///
/// This class provides a focused view of a subtree starting from the [origin]
/// node. It is used to analyze and interact with a specific part of the widget
/// tree, isolated from the rest. Each instance of this class captures the state
/// and structure of the subtree at a specific point in time, facilitating
/// targeted analysis and debugging within that scope.
///
/// The snapshot includes various utility methods to traverse and inspect the
/// subtree, such as obtaining all elements, widgets, and nodes in depth-first
/// order. It also manages the lifecycle of the snapshot, ensuring its validity
/// only within the current frame.
class ScopedWidgetTreeSnapshot {
  /// This constructor initializes a snapshot of a subtree, starting at the
  /// provided [origin]. It captures the state of the subtree for further
  /// analysis or operations.
  ScopedWidgetTreeSnapshot({required this.origin, required this.parentScope});

  /// The root node of the subtree to be captured in this snapshot.
  final WidgetTreeNode origin;

  /// The parent scope from which this subtree snapshot is derived.
  final ScopedWidgetTreeSnapshot? parentScope;

  /// Returns `true` if the snapshot represents the state of the widgets
  /// as of the current frame. If a new frame has been pumped,
  /// it returns `false`, indicating that the snapshot is outdated.
  bool get isFromThisFrame => root.isFromThisFrame;

  void _ensureSnapshotIsFromThisFrame() {
    if (isFromThisFrame) {
      return;
    }
    throw StateError(
      'WidgetTreeSnapshot is not valid anymore. '
      'It is only valid until the next frame is pumped.',
    );
  }

  List<WidgetTreeNode>? _allNodesCache;

  /// Returns all [WidgetTreeNode] in tree in depth-first order
  ///
  /// The tree is immutable for the lifetime of this snapshot (one frame),
  /// the traversal happens only once and is cached afterwards.
  List<WidgetTreeNode> get allNodes {
    _ensureSnapshotIsFromThisFrame();
    final cached = _allNodesCache;
    if (cached != null) {
      return cached;
    }
    final List<WidgetTreeNode> depthFirstElements = [];
    final List<WidgetTreeNode> stack = [];

    void fill(WidgetTreeNode snapshot) {
      final List<WidgetTreeNode> reversed = <WidgetTreeNode>[];
      for (final WidgetTreeNode child in snapshot.children) {
        reversed.add(child);
      }
      while (reversed.isNotEmpty) {
        stack.add(reversed.removeLast());
      }
    }

    fill(origin);
    while (stack.isNotEmpty) {
      final next = stack.removeLast();
      depthFirstElements.add(next);
      fill(next);
    }
    QueryStatsCounter.nodesTraversed += depthFirstElements.length;
    final nodes = List<WidgetTreeNode>.unmodifiable(depthFirstElements);
    _allNodesCache = nodes;
    return nodes;
  }

  /// Returns the Elements in depth-first order
  List<Element> get allElements {
    _ensureSnapshotIsFromThisFrame();
    return allNodes.map((it) => it.element).toList();
  }

  /// Returns the Widgets in depth-first order
  List<Widget> get allWidgets {
    _ensureSnapshotIsFromThisFrame();
    return allNodes.map((it) => it.element.widget).toList();
  }

  /// The root of the widget tree
  WidgetTreeSnapshot get root {
    if (parentScope == null) {
      return this as WidgetTreeSnapshot;
    }
    return parentScope!.root;
  }

  /// Creates a scoped snapshot of the subtree starting at [origin]
  ScopedWidgetTreeSnapshot scope(WidgetTreeNode origin) {
    _ensureSnapshotIsFromThisFrame();
    return ScopedWidgetTreeSnapshot(origin: origin, parentScope: this);
  }

  /// Returns the scopes from closest to root
  List<ScopedWidgetTreeSnapshot> get scopes {
    _ensureSnapshotIsFromThisFrame();
    final List<ScopedWidgetTreeSnapshot> list = [];
    ScopedWidgetTreeSnapshot? next = parentScope;
    while (next != null) {
      list.add(next);
      next = next.parentScope;
    }
    return list;
  }

  @override
  String toString() {
    return 'ScopedWidgetTreeSnapshot{origin: ${origin.element.widget.runtimeType}}';
  }

  /// Returns a detailed string representation of the subtree starting at the
  /// origin.
  ///
  /// This method provides a depth-first traversal representation of the
  /// subtree, showing detailed information about each widget in the hierarchy.
  /// It is particularly useful for debugging and visualizing the structure of
  /// the subtree.
  ///
  /// #### Example usage:
  /// ```dart
  /// final WidgetTreeSnapshot snapshot = currentWidgetTreeSnapshot();
  /// final ScopedWidgetTreeSnapshot scopedSnapshot = snapshot.scope(snapshot.origin);
  /// final String deepString = scopedSnapshot.toStringDeep();
  /// ```
  String toStringDeep() {
    try {
      return origin.element.toStringDeep();
      // Element.widget deliberately throws a TypeError after unmounting.
      // ignore: avoid_catching_errors
    } on TypeError {
      // Timeline events may be added while Flutter is unmounting the tree.
      // The captured widgets remain valid after their Elements become defunct.
      final buffer = StringBuffer();
      final stack = <(WidgetTreeNode, int)>[(origin, 0)];
      while (stack.isNotEmpty) {
        final (node, depth) = stack.removeLast();
        buffer
          ..write('  ' * depth)
          ..writeln(node.widget.toStringShort());
        for (final child in node.children.reversed) {
          stack.add((child, depth + 1));
        }
      }
      return buffer.toString();
    }
  }

  /// [toStringDeep], read now and rendered when the returned function is
  /// first called.
  ///
  /// Rendering the text of a big tree takes a few hundred milliseconds, twenty
  /// times what reading its descriptions does. A timeline captures the tree of
  /// every frame it records an event in, but most of its reports are never
  /// written, so the rendering waits until one is.
  String Function() toStringDeepLater() {
    final DiagnosticsNode frozen;
    try {
      frozen = freezeDiagnostics(origin.element.toDiagnosticsNode());
      // Element.widget deliberately throws a TypeError after unmounting.
      // ignore: avoid_catching_errors
    } on TypeError {
      final text = toStringDeep();
      return () => text;
    }
    String? text;
    // The same arguments Element.toStringDeep renders with.
    return () => text ??= frozen.toStringDeep();
  }
}

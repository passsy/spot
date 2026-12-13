import 'dart:developer' as developer;

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/src/flutter/frame_clock.dart';
import 'package:spot/src/spot/diagnostic_props.dart';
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

  /// The captured widgets as an indented text tree, one widget per line.
  ///
  /// Unlike [toStringDeep], which describes the live elements, this reads only
  /// what the snapshot captured, so it stays correct after the frame is gone.
  String toWidgetStringDeep() => _widgetsToStringDeep(origin);

  /// Measures where the render boxes of this frame sit in a screenshot.
  ///
  /// Bounds come from live render objects, so they are only correct while
  /// this snapshot [isFromThisFrame].
  ///
  /// Walks the render tree once, from [captureRenderObject] down, and hands
  /// each transform on to the children. Asking every box for its transform
  /// climbs back up to the capture each time, which took 16 times as long on
  /// a screen with 19k widgets.
  ///
  /// Render objects outside the captured repaint boundary have no entry.
  Map<RenderObject, Rect> boundsInCapture({
    required RenderObject captureRenderObject,
    required Rect capturePaintBounds,
  }) {
    final bounds = Map<RenderObject, Rect>.identity();
    _walkRenderTreeWithBounds(
      captureRenderObject: captureRenderObject,
      capturePaintBounds: capturePaintBounds,
      bounds: bounds,
    );
    return bounds;
  }

  /// Captures both screenshot-relative bounds and lightweight
  /// [RenderObjectSnapshot]s in a single walk of the render tree.
  ///
  /// Only use when [captureRenderObject] is the root render object of this
  /// snapshot, so the single walk visits every render object in the tree.
  /// Otherwise use [boundsInCapture] and [snapshotRenderObjects] separately.
  ({
    Map<RenderObject, Rect> bounds,
    Map<RenderObject, RenderObjectSnapshot> snapshots,
  })
  captureRenderBoundsAndSnapshots({
    required RenderObject captureRenderObject,
    required Rect capturePaintBounds,
  }) {
    final bounds = Map<RenderObject, Rect>.identity();
    final snapshots = Map<RenderObject, RenderObjectSnapshot>.identity();
    _walkRenderTreeWithBounds(
      captureRenderObject: captureRenderObject,
      capturePaintBounds: capturePaintBounds,
      bounds: bounds,
      snapshots: snapshots,
    );
    return (bounds: bounds, snapshots: snapshots);
  }

  /// Reads core layout and runtime fields from every attached render object of
  /// this frame directly, without calling [RenderObject.toDiagnosticsNode] or
  /// formatting strings.
  ///
  /// Render objects are mutable and keep no history, so this is only correct
  /// while this snapshot [isFromThisFrame].
  Map<RenderObject, RenderObjectSnapshot> snapshotRenderObjects() {
    final snapshots = Map<RenderObject, RenderObjectSnapshot>.identity();
    final root = origin.renderObject;
    if (root == null || !root.attached) {
      return snapshots;
    }
    final stack = <RenderObject>[root];
    while (stack.isNotEmpty) {
      final renderObject = stack.removeLast();
      if (renderObject is RenderBox && !renderObject.hasSize) {
        continue;
      }
      final snapshot = _snapshotRenderObject(renderObject);
      if (snapshot != null) {
        snapshots[renderObject] = snapshot;
      }
      renderObject.visitChildren(stack.add);
    }
    return snapshots;
  }

  void _walkRenderTreeWithBounds({
    required RenderObject captureRenderObject,
    required Rect capturePaintBounds,
    required Map<RenderObject, Rect> bounds,
    Map<RenderObject, RenderObjectSnapshot>? snapshots,
  }) {
    if (!captureRenderObject.attached) {
      return;
    }
    final originOffset = -capturePaintBounds.topLeft;
    final stack = <(RenderObject, Matrix4)>[
      (captureRenderObject, Matrix4.identity()),
    ];
    while (stack.isNotEmpty) {
      final (renderObject, transform) = stack.removeLast();
      if (renderObject is RenderBox) {
        if (!renderObject.hasSize) {
          // Never laid out, like a route kept alive below an opaque one. It
          // cannot say where its children are, so none of them has a place.
          continue;
        }
        final rect = MatrixUtils.transformRect(
          transform,
          Offset.zero & renderObject.size,
        );
        bounds[renderObject] = rect.shift(originOffset);
      }
      if (snapshots != null) {
        final snapshot = _snapshotRenderObject(renderObject);
        if (snapshot != null) {
          snapshots[renderObject] = snapshot;
        }
      }
      renderObject.visitChildren((child) {
        final childTransform = Matrix4.copy(transform);
        renderObject.applyPaintTransform(child, childTransform);
        stack.add((child, childTransform));
      });
    }
  }

  /// Describes the render objects of this frame, each of them once.
  ///
  /// Render objects are mutable and keep no history, so this is only correct
  /// while this snapshot [isFromThisFrame].
  ///
  /// Most widgets have no render object of their own and show the one of a
  /// descendant. Describing per widget described the same render object
  /// twice on average.
  Map<RenderObject, List<RenderProperty>> describeRenderObjects() {
    final described = Map<RenderObject, List<RenderProperty>>.identity();
    final stack = <WidgetTreeNode>[origin];
    while (stack.isNotEmpty) {
      final node = stack.removeLast();
      final renderObject = node.renderObject;
      if (renderObject != null) {
        described[renderObject] ??= _renderPropertiesOf(renderObject);
      }
      stack.addAll(node.children);
    }
    return described;
  }

  /// Creates a JSON-compatible tree for offline inspection.
  ///
  /// The widgets are read from what the snapshot captured, which is correct
  /// long after the frame is gone, also once the tree is unmounted.
  ///
  /// The render objects are not: the next frame lays them out again. Pass
  /// what [boundsInCapture] and either [describeRenderObjects] or
  /// [snapshotRenderObjects] read while the frame was current as [bounds],
  /// [renderProperties], or [renderSnapshots]. When both [renderProperties]
  /// and [renderSnapshots] are omitted, [describeRenderObjects] is read now,
  /// which is only correct while this snapshot [isFromThisFrame].
  ///
  /// Bounds are in the coordinate space of the screenshot that rendered
  /// [capturePaintBounds] of [captureRenderObject]. Widgets outside of it
  /// remain inspectable but have no bounds.
  Map<String, dynamic> toStructuredData({
    RenderObject? captureRenderObject,
    Rect? capturePaintBounds,
    Map<RenderObject, Rect>? bounds,
    Map<RenderObject, List<RenderProperty>>? renderProperties,
    Map<RenderObject, RenderObjectSnapshot>? renderSnapshots,
  }) {
    if (renderProperties != null && renderSnapshots != null) {
      throw ArgumentError(
        'Pass either renderProperties or renderSnapshots, not both. '
        'renderSnapshots would be ignored.',
      );
    }
    Map<RenderObject, Rect> measureNow() {
      if (captureRenderObject == null || capturePaintBounds == null) {
        return const {};
      }
      return boundsInCapture(
        captureRenderObject: captureRenderObject,
        capturePaintBounds: capturePaintBounds,
      );
    }

    final measured = bounds ?? measureNow();
    final described =
        renderProperties ??
        (renderSnapshots == null ? describeRenderObjects() : null);
    final creators = _creatorChains(origin);
    final complete = Map<RenderObject, List<Map<String, String>>>.identity();
    int nextId = 0;

    List<Map<String, String>> renderPropertiesOf(RenderObject? renderObject) {
      if (renderObject == null) {
        return const [];
      }
      if (described != null) {
        return complete[renderObject] ??= _renderPropertyMaps(
          described[renderObject] ?? const [],
          // Every render object that names a creator has one among the nodes.
          creator: creators[renderObject] ?? '',
        );
      }
      return complete[renderObject] ??=
          renderSnapshots![renderObject]?.toPropertyMaps(
            creator: renderObject is RenderView ? null : creators[renderObject],
          ) ??
          const [];
    }

    Map<String, dynamic> serialize(WidgetTreeNode node) {
      final renderObject = node.renderObject;
      final rect = measured[renderObject];
      final widget = node.widget;

      return {
        'id': (nextId++).toString(),
        'name': widget.runtimeType.toString(),
        'description': widget.toStringShort(),
        'elementType': node.element.runtimeType.toString(),
        'renderObjectType': renderObject?.runtimeType.toString(),
        'isUserCode': widgetLocationOf(widget)?.isUserCode,
        'offstage': node.isOffstage,
        'bounds': rect == null
            ? null
            : {
                'x': rect.left,
                'y': rect.top,
                'width': rect.width,
                'height': rect.height,
              },
        'widgetProperties': _widgetPropertiesOf(widget),
        'renderProperties': renderPropertiesOf(renderObject),
        'children': node.children.map(serialize).toList(growable: false),
      };
    }

    return {
      'captureWidth': capturePaintBounds?.width,
      'captureHeight': capturePaintBounds?.height,
      'root': serialize(origin),
    };
  }
}

/// [widget] with its properties, as `Text("Hello", textAlign: center)`, the
/// way an element dump shows it.
///
/// shortcut: a property that refers to a mutable object, such as a
/// `TextEditingController` or a `ScrollController`, is described as that
/// object is when the report is written, not as it was in the frame of the
/// snapshot. `Timeline.captureNextFrameInFull` describes a frame while it is
/// current. Doing that for every widget holding a `Listenable` on every frame
/// cost ~2 ms per step on a 6,800-widget screen, so it is left to debugging.
String _describeWidget(Widget widget) {
  List<String> properties = const [];
  try {
    properties = diagnosticPropsOf(widget)
        .where((it) => !it.isFiltered(DiagnosticLevel.info))
        .map((it) => it.toString())
        .toList();
  } catch (error, stackTrace) {
    developer.log(
      'Could not describe the properties of a widget',
      name: 'spot.widget_tree',
      error: error,
      stackTrace: stackTrace,
    );
  }
  if (properties.isEmpty) {
    return widget.toStringShort();
  }
  return '${widget.toStringShort()}(${properties.join(', ')})';
}

/// The properties of [widget], read through the cache every other caller uses.
///
/// Described when the report is written, see the shortcut on
/// [_describeWidget].
///
/// A snapshot walks the whole tree, so filling properties here again would
/// undo the caching for every widget the test goes on to inspect.
List<Map<String, String>> _widgetPropertiesOf(Widget widget) {
  return _describe(() => diagnosticPropsOf(widget));
}

/// Core layout and mutable runtime fields copied directly from a [RenderObject]
/// while its frame is current.
///
/// Unlike [RenderProperty] (which runs [RenderObject.toDiagnosticsNode] and
/// formats every diagnostic property into a string), this reads immutable
/// fields directly during the render-tree walk so passing tests in
/// `reportOnError` mode pay almost nothing per frame. Values are formatted into
/// report maps only when [toPropertyMaps] is called while writing a report.
@immutable
class RenderObjectSnapshot {
  /// Creates a lightweight snapshot of a render object's fields.
  const RenderObjectSnapshot({
    this.size,
    this.constraints,
    this.geometry,
    this.parentOffset,
    this.flex,
    this.flexFit,
    this.sliverPaintOffset,
    this.sliverLayoutOffset,
    this.sliverIndex,
    this.keepAlive = false,
    this.scrollOffset,
    this.animatedOpacity,
    this.selection,
  });

  /// The laid-out logical size of a [RenderBox].
  final Size? size;

  /// The layout constraints of a [RenderBox] or [RenderSliver].
  final Constraints? constraints;

  /// The layout geometry of a [RenderSliver].
  final SliverGeometry? geometry;

  /// The offset from [BoxParentData.offset].
  final Offset? parentOffset;

  /// The flex factor from [FlexParentData.flex].
  final int? flex;

  /// The flex fit from [FlexParentData.fit].
  final FlexFit? flexFit;

  /// The paint offset from [SliverPhysicalParentData.paintOffset].
  final Offset? sliverPaintOffset;

  /// The layout offset from [SliverLogicalParentData.layoutOffset].
  final double? sliverLayoutOffset;

  /// The child index from [SliverMultiBoxAdaptorParentData.index].
  final int? sliverIndex;

  /// Whether [KeepAliveParentDataMixin.keepAlive] keeps a sliver child alive.
  final bool keepAlive;

  /// The scroll offset in pixels of a [RenderViewportBase] or [RenderEditable].
  final double? scrollOffset;

  /// The current animated opacity of a [RenderAnimatedOpacityMixin].
  final double? animatedOpacity;

  /// The text selection of a [RenderEditable].
  final TextSelection? selection;

  /// Formats the captured fields into the property list shown in reports.
  List<Map<String, String>> toPropertyMaps({String? creator}) {
    final properties = <Map<String, String>>[];
    if (creator != null && creator.isNotEmpty) {
      properties.add({'name': 'creator', 'value': creator});
    }
    final parentDataDescription = _describeParentData();
    if (parentDataDescription != null) {
      properties.add({'name': 'parentData', 'value': parentDataDescription});
    }
    if (constraints != null) {
      properties.add({'name': 'constraints', 'value': constraints.toString()});
    }
    if (size != null) {
      properties.add({'name': 'size', 'value': size.toString()});
    }
    if (geometry != null) {
      properties.add({'name': 'geometry', 'value': geometry.toString()});
    }
    if (scrollOffset != null) {
      // Named like the `offset` property of the full diagnostics, which
      // describes the whole scroll position rather than just its pixels.
      properties.add({
        'name': 'offset',
        'value': scrollOffset!.toStringAsFixed(1),
      });
    }
    if (animatedOpacity != null) {
      properties.add({
        'name': 'opacity',
        'value': animatedOpacity!.toStringAsFixed(2),
      });
    }
    if (selection != null) {
      properties.add({'name': 'selection', 'value': selection.toString()});
    }
    return List.unmodifiable(properties);
  }

  String? _describeParentData() {
    if (parentOffset != null) {
      final buffer = StringBuffer('offset=$parentOffset');
      if (flex != null) {
        buffer.write('; flex=$flex');
      }
      if (flexFit != null) {
        buffer.write('; fit=$flexFit');
      }
      return buffer.toString();
    }
    if (sliverPaintOffset != null) {
      return 'paintOffset=$sliverPaintOffset';
    }
    if (sliverLayoutOffset != null) {
      // The format of SliverMultiBoxAdaptorParentData.toString().
      final index = sliverIndex == null ? '' : 'index=$sliverIndex; ';
      final alive = keepAlive ? 'keepAlive; ' : '';
      return '$index$alive'
          'layoutOffset=${sliverLayoutOffset!.toStringAsFixed(1)}';
    }
    return null;
  }
}

RenderObjectSnapshot? _snapshotRenderObject(RenderObject renderObject) {
  Size? size;
  Constraints? constraints;
  SliverGeometry? geometry;
  if (renderObject is RenderBox) {
    if (renderObject.hasSize) {
      size = renderObject.size;
      constraints = renderObject.constraints;
    }
  } else if (renderObject is RenderSliver) {
    final sliverGeometry = renderObject.geometry;
    if (sliverGeometry != null) {
      geometry = sliverGeometry;
      constraints = renderObject.constraints;
    }
  }

  Offset? parentOffset;
  int? flex;
  FlexFit? flexFit;
  Offset? sliverPaintOffset;
  double? sliverLayoutOffset;
  int? sliverIndex;
  bool keepAlive = false;
  final parentData = renderObject.parentData;
  if (parentData is BoxParentData) {
    parentOffset = parentData.offset;
    if (parentData is FlexParentData) {
      flex = parentData.flex;
      flexFit = parentData.fit;
    }
  } else if (parentData is SliverPhysicalParentData) {
    sliverPaintOffset = parentData.paintOffset;
  } else if (parentData is SliverLogicalParentData) {
    sliverLayoutOffset = parentData.layoutOffset;
    if (parentData is SliverMultiBoxAdaptorParentData) {
      sliverIndex = parentData.index;
      keepAlive = parentData.keepAlive;
    }
  }

  double? scrollOffset;
  double? animatedOpacity;
  TextSelection? selection;
  if (renderObject is RenderViewportBase) {
    final offset = renderObject.offset;
    if (offset.hasPixels) {
      scrollOffset = offset.pixels;
    }
  } else if (renderObject is RenderAnimatedOpacityMixin) {
    animatedOpacity = renderObject.opacity.value;
  } else if (renderObject is RenderEditable) {
    selection = renderObject.selection;
    final offset = renderObject.offset;
    if (offset.hasPixels) {
      scrollOffset = offset.pixels;
    }
  }

  if (size == null &&
      constraints == null &&
      geometry == null &&
      parentOffset == null &&
      sliverPaintOffset == null &&
      sliverLayoutOffset == null &&
      scrollOffset == null &&
      animatedOpacity == null &&
      selection == null) {
    return null;
  }

  return RenderObjectSnapshot(
    size: size,
    constraints: constraints,
    geometry: geometry,
    parentOffset: parentOffset,
    flex: flex,
    flexFit: flexFit,
    sliverPaintOffset: sliverPaintOffset,
    sliverLayoutOffset: sliverLayoutOffset,
    sliverIndex: sliverIndex,
    keepAlive: keepAlive,
    scrollOffset: scrollOffset,
    animatedOpacity: animatedOpacity,
    selection: selection,
  );
}

/// The name and value a render object gave one of its diagnostic properties.
///
/// Recorded for the failing frame and for timeline modes that always write a
/// report, so the report shows full render-object diagnostics there.
@immutable
class RenderProperty {
  /// Creates the [value] a render object gave its property [name].
  const RenderProperty({required this.name, required this.value});

  /// The name of the property, like `constraints`.
  final String name;

  /// What the property said while its frame was current.
  ///
  /// `null` for `creator`. It is the one costly property, and
  /// [WidgetTreeSnapshot.toStructuredData] builds it from the captured widgets.
  final String? value;

  @override
  bool operator ==(Object other) {
    return other is RenderProperty &&
        other.name == name &&
        other.value == value;
  }

  @override
  int get hashCode => Object.hash(name, value);

  @override
  String toString() => '$name: $value';
}

/// What each render object said when it was last described.
///
/// Most render objects say the same from one frame to the next. Handing out
/// the list of the earlier frame again, instead of an equal new one, lets the
/// frames of a test share it. A long test on a large screen would otherwise
/// keep several megabytes of descriptions per frame.
final Expando<List<RenderProperty>> _lastDescribed = Expando();

/// The properties of [renderObject], filled every time they are asked for.
///
/// A render object is mutable, so unlike a widget it cannot cache what it
/// filled in for a snapshot taken earlier.
List<RenderProperty> _renderPropertiesOf(RenderObject renderObject) {
  final described = _describeRenderObject(renderObject);
  final last = _lastDescribed[renderObject];
  if (listEquals(last, described)) {
    return last!;
  }
  _lastDescribed[renderObject] = described;
  return described;
}

List<RenderProperty> _describeRenderObject(RenderObject renderObject) {
  try {
    return renderObject
        .toDiagnosticsNode()
        .getProperties()
        .where((it) => it.name != null)
        .map((it) {
          return RenderProperty(
            name: it.name!,
            value: _isCreator(it) ? null : it.toDescription(),
          );
        })
        .toList(growable: false);
  } catch (error, stackTrace) {
    developer.log(
      'Could not describe the properties of a render object',
      name: 'spot.widget_tree',
      error: error,
      stackTrace: stackTrace,
    );
    return const [];
  }
}

/// Whether [property] is the `creator` of a render object, the chain of
/// widgets that led to it.
///
/// Describing it names twelve elements, for every render object. That took
/// longer than all the other properties together, and the captured widgets
/// say the same at any later time, see [_creatorChains].
bool _isCreator(DiagnosticsNode property) => property.value is DebugCreator;

/// [described] the way a report lists properties, with [creator] as the value
/// that was left out when they were recorded.
List<Map<String, String>> _renderPropertyMaps(
  List<RenderProperty> described, {
  required String creator,
}) {
  return described
      .map((it) => {'name': it.name, 'value': it.value ?? creator})
      .toList(growable: false);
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

/// What `creator` says for each render object below [origin]: the widget that
/// created it and its ancestors.
///
/// The same text as [DebugCreator.toString], which reads it from the live
/// elements. The captured widgets give the same answer at any later time.
Map<RenderObject, String> _creatorChains(WidgetTreeNode origin) {
  final chains = Map<RenderObject, String>.identity();
  final stack = <WidgetTreeNode>[origin];
  while (stack.isNotEmpty) {
    final node = stack.removeLast();
    final renderObject = node.renderObject;
    if (renderObject != null) {
      // Only the element that created the render object, not the widgets
      // above it that merely show it.
      if (node.element is RenderObjectElement) {
        chains[renderObject] = _creatorChain(node);
      }
    }
    stack.addAll(node.children);
  }
  return chains;
}

/// As many widgets as [Element.debugGetCreatorChain] names for a render
/// object.
const int _creatorChainLength = 12;

String _creatorChain(WidgetTreeNode creator) {
  final chain = <String>[];
  WidgetTreeNode? node = creator;
  while (chain.length < _creatorChainLength && node != null) {
    chain.add(node.widget.toStringShort());
    node = node.parent;
  }
  if (node != null) {
    chain.add('\u22EF');
  }
  return chain.join(' \u2190 ');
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
      return _widgetsToStringDeep(origin);
    }
  }
}

/// The captured widgets below [origin], one per line, indented by depth.
///
/// The captured widgets remain valid after their Elements become defunct, so
/// this works for any snapshot, however old.
String _widgetsToStringDeep(WidgetTreeNode origin) {
  final buffer = StringBuffer();
  final stack = <(WidgetTreeNode, int)>[(origin, 0)];
  while (stack.isNotEmpty) {
    final (node, depth) = stack.removeLast();
    buffer
      ..write('  ' * depth)
      ..writeln(_describeWidget(node.widget));
    for (final child in node.children.reversed) {
      stack.add((child, depth + 1));
    }
  }
  return buffer.toString();
}

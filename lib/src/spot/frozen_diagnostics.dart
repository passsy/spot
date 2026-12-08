import 'package:flutter/foundation.dart';

/// Copies [node] and everything [DiagnosticsNode.toStringDeep] reads of it,
/// so the text can be rendered later and still shows what it shows now.
///
/// Rendering the text of a big widget tree takes a few hundred milliseconds,
/// nearly all of it spent laying out lines rather than reading the tree. The
/// descriptions are what change with the next frame, and reading those is
/// about twenty times cheaper than rendering, so only they are read now.
///
/// Each description is read with the configuration of its parent, which is
/// what the renderer would pass, so a frozen tree renders to the same text as
/// the live one. Properties filtered below [minLevel] are dropped, and
/// [minLevel] has to be the level the frozen tree is rendered with.
DiagnosticsNode freezeDiagnostics(
  DiagnosticsNode node, {
  DiagnosticLevel minLevel = DiagnosticLevel.debug,
}) {
  return _FrozenDiagnosticsNode(
    node,
    parentConfiguration: null,
    minLevel: minLevel,
  );
}

/// A [DiagnosticsNode] that answers from values copied off another one.
///
/// Its [textTreeConfiguration] is derived from [style] like the one of the
/// original, no node in Flutter configures its text any other way.
class _FrozenDiagnosticsNode extends DiagnosticsNode {
  _FrozenDiagnosticsNode(
    DiagnosticsNode node, {
    required TextTreeConfiguration? parentConfiguration,
    required DiagnosticLevel minLevel,
  }) : level = node.level,
       emptyBodyDescription = node.emptyBodyDescription,
       allowWrap = node.allowWrap,
       allowNameWrap = node.allowNameWrap,
       allowTruncate = node.allowTruncate,
       _description = node.toDescription(
         parentConfiguration: parentConfiguration,
       ),
       super(
         name: node.name,
         style: node.style,
         showName: node.showName,
         showSeparator: node.showSeparator,
         linePrefix: node.linePrefix,
       ) {
    final configuration = textTreeConfiguration;
    for (final property in node.getProperties()) {
      if (property.isFiltered(minLevel)) {
        continue;
      }
      _properties.add(
        _FrozenDiagnosticsNode(
          property,
          parentConfiguration: configuration,
          minLevel: minLevel,
        ),
      );
    }
    for (final child in node.getChildren()) {
      _children.add(
        _FrozenDiagnosticsNode(
          child,
          parentConfiguration: configuration,
          minLevel: minLevel,
        ),
      );
    }
  }

  final String _description;
  final List<DiagnosticsNode> _properties = [];
  final List<DiagnosticsNode> _children = [];

  @override
  final DiagnosticLevel level;

  @override
  final String? emptyBodyDescription;

  @override
  final bool allowWrap;

  @override
  final bool allowNameWrap;

  @override
  final bool allowTruncate;

  /// The original value stays behind, only its description was copied.
  @override
  Object? get value => null;

  @override
  String toDescription({TextTreeConfiguration? parentConfiguration}) {
    return _description;
  }

  @override
  List<DiagnosticsNode> getProperties() => _properties;

  @override
  List<DiagnosticsNode> getChildren() => _children;
}

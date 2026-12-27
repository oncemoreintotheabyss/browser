import JSParser

/// Each function's [[SourceText]]: the text its node matched, except for a
/// method, whose text starts at its MethodDefinition (with `get`, `set`,
/// `async`, `*`, and the key), and a class constructor, whose text is the
/// whole class.
extension CompilationUnit {
  /// The source text of the function or class whose code `node` opens.
  func sourceText(of node: JSNodeID) -> SourceText {
    sourceText(of: sourceRanges[node] ?? tree[node].range)
  }

  /// The source text of a range of the tree's UTF-8 offsets.
  func sourceText(of range: JSSourceRange) -> SourceText {
    let start = lines.utf16Offset(of: Int(range.start))
    let end = lines.utf16Offset(of: Int(range.end))
    return SourceText(source: sourceCodeUnits, range: start..<end)
  }

  mutating func indexSourceRanges() {
    for node in tree.nodes {
      switch node.kind {
      case .property(_, let value, let kind, let flags)
      where kind != .initializer || flags.contains(.method):
        sourceRanges[value] = node.range
      case .methodDefinition(_, let value, let kind, _) where kind != .constructor:
        sourceRanges[value] = node.range
      case .classDeclaration(let parts), .classExpression(let parts):
        for element in tree[parts.body] {
          guard case .methodDefinition(_, let value, .constructor, _) = tree[element].kind
          else { continue }
          sourceRanges[value] = node.range
        }
      default: break
      }
    }
  }
}

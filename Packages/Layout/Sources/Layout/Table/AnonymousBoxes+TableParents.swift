import StyleOutput

extension AnonymousBoxes {
  /// `container`, which is not a table or a part of one that holds others,
  /// with an anonymous table around each run of table parts in it, white space
  /// between them included: an inline table in an inline box, and a
  /// block-level one anywhere else. Cells in the run get their rows from
  /// ``fixingTable(_:)``.
  ///
  /// [CSS Tables 3, section 2.2.1, "Generate missing parents"](https://drafts.csswg.org/css-tables-3/#fixup-algorithm)
  ///
  /// The items of a flex or grid container need none of this: Style has made
  /// them blocks.
  static func wrappingTableParts(in container: Box) -> Box {
    guard container.children.contains(where: { $0.tablePart != nil }) else { return container }
    var result = container
    result.children = []
    var run: [Box] = []
    /// White space after the last part of the run, which is between two parts
    /// only if another follows.
    var space: [Box] = []
    func endRun() {
      if !run.isEmpty { result.children.append(anonymousTable(holding: run, in: container)) }
      result.children += space
      run = []
      space = []
    }
    for child in container.children {
      if child.tablePart != nil {
        run += space + [child]
        space = []
      } else if !run.isEmpty, child.isCollapsibleWhiteSpace {
        space.append(child)
      } else {
        endRun()
        result.children.append(child)
      }
    }
    endRun()
    return result
  }

  private static func anonymousTable(holding parts: [Box], in container: Box) -> Box {
    let isInline = container.kind == .inline
    var table = Box(
      kind: isInline ? .atomicInline : .block, node: nil,
      style: ComputedStyle(inheritingFrom: container.style), children: parts)
    table.style.display = .box(
      outside: isInline ? .inline : .block, inside: .table, isListItem: false)
    return fixingTable(table)
  }
}

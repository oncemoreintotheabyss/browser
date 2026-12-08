extension BlockWidth {
  /// A table's width and margins (CSS 2, section 17.5.2.2): its `width`
  /// when it is not `auto`, else shrink-to-fit around its columns, and
  /// never less than its columns' minimum (`contents`); `auto` margins then
  /// center it, as section 10.3.3 does for any block, unless the table is
  /// itself shrink-to-fit (inline or floating), whose `auto` margins are 0.
  func resolvedTable(isShrinkToFit: Bool) -> Solution {
    let columns = contents()
    var solution = isShrinkToFit ? resolvedShrinkingToFit() : resolved()
    if !isShrinkToFit, style.width == .auto {
      let marginLeft = margin(style.marginLeft) ?? 0
      let marginRight = margin(style.marginRight) ?? 0
      let available = containingBlock.width - marginLeft - marginRight - edges.horizontal
      solution = solved(width: min(max(columns.minimum, available), columns.maximum))
    }
    if solution.content < columns.minimum {
      solution = solved(width: columns.minimum)
    }
    return solution
  }
}

extension IntrinsicWidths {
  /// The widths of a table's content box, whose border box is at least as wide
  /// as each caption's min-content contribution (the "caption width minimum",
  /// [CSS Tables 3, section 3.9.1](https://drafts.csswg.org/css-tables-3/#computing-the-table-width)).
  func tableContentSizes(of table: Box) -> IntrinsicSizes {
    var sizes = columnSizes(of: table)
    let captions = table.captions.map { contribution(of: $0).minimum }
    guard let widest = captions.max() else { return sizes }
    let edges = BoxEdges(style: table.style, containingBlockWidth: 0)
    sizes.minimum = max(sizes.minimum, widest - edges.horizontal)
    sizes.maximum = max(sizes.maximum, sizes.minimum)
    sizes.fitContentLimit = sizes.fitContentLimit.map { max($0, sizes.minimum) }
    return sizes
  }

  /// The widths the columns ask for. The fixed algorithm reads only its
  /// columns' own widths for the least the table can be, and what its cells
  /// contain still makes its max-content width
  /// ([CSS Tables 3, section 3.9.3.1](https://drafts.csswg.org/css-tables-3/#changes-to-width-distribution-in-fixed-mode)).
  private func columnSizes(of table: Box) -> IntrinsicSizes {
    var sizes = TableColumns(table: table, measurer: measurer).tableSizes
    guard table.hasFixedTableLayout else { return sizes }
    sizes.minimum = FixedTableColumns(table: table).minimum
    sizes.maximum = max(sizes.maximum, sizes.minimum)
    return sizes
  }
}

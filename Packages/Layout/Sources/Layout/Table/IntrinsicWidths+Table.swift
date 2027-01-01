extension IntrinsicWidths {
  /// The widths of a table's content box. The fixed algorithm reads only its
  /// columns' own widths for the least the table can be, and what its cells
  /// contain still makes its max-content width
  /// ([CSS Tables 3, section 3.9.3.1](https://drafts.csswg.org/css-tables-3/#changes-to-width-distribution-in-fixed-mode)).
  func tableContentSizes(of table: Box) -> IntrinsicSizes {
    var sizes = TableColumns(table: table, measurer: measurer).tableSizes
    guard table.hasFixedTableLayout else { return sizes }
    sizes.minimum = FixedTableColumns(table: table).minimum
    sizes.maximum = max(sizes.maximum, sizes.minimum)
    return sizes
  }
}

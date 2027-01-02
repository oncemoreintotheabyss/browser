/// One cell of a table and the slots of the table's grid it takes: those of
/// `columns` in the rows of `rows`, which number the rows of its row group.
struct TableCell {
  var box: Box
  var columns: Range<Int>
  var rows: Range<Int>

  /// Whether `empty-cells` is `hide` and there is nothing in the cell.
  ///
  /// [CSS Tables 3, section 5.2](https://drafts.csswg.org/css-tables-3/#empty-cell-rendering):
  /// "An empty cell is a table-cell containing neither: floating content, nor
  /// in-flow content (other than white space that has been collapsed away by
  /// the white-space property handling)."
  var isHiddenWhenEmpty: Bool {
    box.style.emptyCells == .hide
      && box.children.allSatisfy { $0.isCollapsibleWhiteSpace || $0.isAbsolutelyPositioned }
  }
}

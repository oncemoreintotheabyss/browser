/// One cell of a table and the slots of the table's grid it takes: those of
/// `columns` in the rows of `rows`, which number the rows of its row group.
struct TableCell {
  var box: Box
  var columns: Range<Int>
  var rows: Range<Int>
}

/// One column's measures
/// ([CSS Tables 3, "Computing column measures"](https://drafts.csswg.org/css-tables-3/#computing-column-measures)),
/// before the table's width is shared out.
struct TableColumn {
  var minimum = 0.0
  var maximum = 0.0

  /// The percentage of the table's width asked for, or 0.
  var percentage = 0.0

  /// Whether a `col`, or a cell in this column alone, has a width that is not
  /// a percentage.
  var isConstrained = false

  /// Whether a cell starts in this column.
  var hasCells = false

  /// Makes the column at least as wide as `minimum` and `maximum`.
  mutating func widen(minimum: Double, maximum: Double) {
    self.minimum = max(self.minimum, minimum)
    self.maximum = max(self.maximum, maximum, self.minimum)
  }
}

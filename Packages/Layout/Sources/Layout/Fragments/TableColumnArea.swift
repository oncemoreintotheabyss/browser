import DisplayList
import StyleOutput

/// Where a column or column group is, for the background it has in a cell.
public struct TableColumnArea: Sendable, Hashable, Codable {
  /// The node whose style has the background.
  public var node: StyledNodeID

  /// From the top of the table's first row to the bottom of its last,
  /// relative to the top-left corner of the cell's own `borderBox`.
  public var rectangle: Rectangle

  /// Creates an area.
  public init(node: StyledNodeID, rectangle: Rectangle) {
    self.node = node
    self.rectangle = rectangle
  }
}

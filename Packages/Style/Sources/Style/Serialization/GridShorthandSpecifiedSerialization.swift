/// `grid` from its longhands' values: CSS Grid Layout 2, section 7.8.
///
/// With the auto longhands at their initial values it is `grid-template`. Otherwise, with no
/// areas, the axis the items flow along has no explicit tracks, and the other axis's auto
/// tracks are `auto`, it is the explicit tracks of one axis and `auto-flow` on the other; it is
/// empty when neither form can write the longhands.
enum GridShorthandSpecifiedSerialization {
  static let longhandNames =
    GridTemplateSpecifiedSerialization.longhandNames + [
      "grid-auto-rows", "grid-auto-columns", "grid-auto-flow",
    ]

  /// The shorthand from its longhands, in `longhandNames`' order.
  static func shorthandValue(_ values: [String]) -> String {
    let (autoRows, autoColumns, flow) = (values[3], values[4], values[5])
    if autoRows == "auto", autoColumns == "auto", flow == "row" {
      return GridTemplateSpecifiedSerialization.shorthandValue(Array(values[0..<3]))
    }
    let (rows, columns, areas) = (values[0], values[1], values[2])
    guard areas == "none" else { return "" }
    let isDense = flow.hasSuffix("dense")
    if flow.hasPrefix("column"), columns == "none", autoRows == "auto" {
      return "\(rows) / " + autoFlow(isDense: isDense, tracks: autoColumns)
    }
    if !flow.hasPrefix("column"), rows == "none", autoColumns == "auto" {
      return autoFlow(isDense: isDense, tracks: autoRows) + " / \(columns)"
    }
    return ""
  }

  /// `auto-flow`, then `dense`, then the auto tracks unless they are `auto`.
  private static func autoFlow(isDense: Bool, tracks: String) -> String {
    var parts = ["auto-flow"]
    if isDense { parts.append("dense") }
    if tracks != "auto" { parts.append(tracks) }
    return parts.joined(separator: " ")
  }
}

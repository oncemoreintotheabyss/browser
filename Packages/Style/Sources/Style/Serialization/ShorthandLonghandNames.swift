/// The longhands of the shorthands `SpecifiedValueSerialization` writes from their longhands,
/// in the shorthand's order.
enum ShorthandLonghandNames {
  /// The shorthands of four sides, top, right, bottom, and left.
  static func sides(of name: String) -> [String]? {
    switch name {
    case "border-color", "border-style", "border-width":
      let part = name.dropFirst("border-".count)
      return ["top", "right", "bottom", "left"].map { "border-\($0)-\(part)" }
    case "inset": return ["top", "right", "bottom", "left"]
    case "margin", "padding": return ["top", "right", "bottom", "left"].map { "\(name)-\($0)" }
    default: return nil
    }
  }

  /// The shorthands of two values, each copied to the other when only one is written.
  static func pair(of name: String) -> [String]? {
    switch name {
    case "border-block-color", "border-block-style", "border-block-width",
      "border-inline-color", "border-inline-style", "border-inline-width":
      let parts = name.split(separator: "-")
      return ["start", "end"].map { "border-\(parts[1])-\($0)-\(parts[2])" }
    case "gap", "grid-gap": return ["row-gap", "column-gap"]
    case "inset-block", "inset-inline", "margin-block", "margin-inline", "padding-block",
      "padding-inline":
      return ["start", "end"].map { "\(name)-\($0)" }
    case "overflow": return ["overflow-x", "overflow-y"]
    case "place-content": return ["align-content", "justify-content"]
    case "place-items": return ["align-items", "justify-items"]
    case "place-self": return ["align-self", "justify-self"]
    default: return nil
    }
  }
}

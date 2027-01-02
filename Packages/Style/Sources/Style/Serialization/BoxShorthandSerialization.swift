import StyleOutput

/// The shorthands of four sides (`margin`, `padding`, `inset`, `border-color`, `border-style`,
/// `border-width`, each side's resolved value) and of two axes (`gap`,
/// `grid-gap`, `overflow`, `place-content`, `place-items`, `place-self`) from their
/// longhands, in the shortest form that sets every longhand, as `getComputedStyle()`
/// resolves them (CSSOM, section 9).
enum BoxShorthandSerialization {
  /// The shorthand's value, or nil for any other name.
  static func shorthandValue(of name: String, in style: ComputedStyle) -> String? {
    if let sides = sides(of: name) {
      return shortestSides(
        sides.map { ComputedValueSerialization.resolvedValue(of: $0, in: style) })
    }
    if name == "overflow-clip-margin" {
      let sides = [
        style.overflowClipMarginTop, style.overflowClipMarginRight,
        style.overflowClipMarginBottom, style.overflowClipMarginLeft,
      ]
      return OverflowClipMarginSerialization.shorthandValue(
        sides.map(OverflowClipMarginSerialization.value))
    }
    guard let pair = pair(of: name) else { return nil }
    let first = ComputedValueSerialization.value(of: pair.first, in: style)
    let second = ComputedValueSerialization.value(of: pair.second, in: style)
    return first == second ? first : "\(first) \(second)"
  }

  /// The longhands of a shorthand of four sides, top, right, bottom, left.
  private static func sides(of name: String) -> [StyleProperty]? {
    switch name {
    case "border-color":
      [.borderTopColor, .borderRightColor, .borderBottomColor, .borderLeftColor]
    case "border-style":
      [.borderTopStyle, .borderRightStyle, .borderBottomStyle, .borderLeftStyle]
    case "border-width":
      [.borderTopWidth, .borderRightWidth, .borderBottomWidth, .borderLeftWidth]
    case "inset": [.top, .right, .bottom, .left]
    case "margin": [.marginTop, .marginRight, .marginBottom, .marginLeft]
    case "padding": [.paddingTop, .paddingRight, .paddingBottom, .paddingLeft]
    default: nil
    }
  }

  /// The longhands of a shorthand of two axes, in the shorthand's order.
  private static func pair(of name: String) -> (first: StyleProperty, second: StyleProperty)? {
    switch name {
    case "gap", "grid-gap": (.rowGap, .columnGap)
    case "overflow": (.overflowX, .overflowY)
    case "place-content": (.alignContent, .justifyContent)
    case "place-items": (.alignItems, .justifyItems)
    case "place-self": (.alignSelf, .justifySelf)
    default: nil
    }
  }

  /// Top, right, bottom, and left, leaving out from the end each side that copies the one
  /// the shorthand would take it from: left from right, bottom from top, right from top.
  static func shortestSides(_ values: [String]) -> String {
    var values = values
    if values[3] == values[1] {
      values.removeLast()
      if values[2] == values[0] {
        values.removeLast()
        if values[1] == values[0] { values.removeLast() }
      }
    }
    return values.joined(separator: " ")
  }
}

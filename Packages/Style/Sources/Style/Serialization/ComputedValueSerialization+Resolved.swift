import StyleOutput

extension ComputedValueSerialization {
  /// The resolved value of a longhand, as `getComputedStyle()` gives it (CSSOM, section 9):
  /// its computed value, but the used color for a color that is `currentcolor`, and the used
  /// length for a `line-height` that is a number.
  public static func resolvedValue(of property: StyleProperty, in style: ComputedStyle) -> String {
    if property == .lineHeight, case .number(let number) = style.lineHeight {
      return pixels(number * style.fontSize)
    }
    let computed = value(of: property, in: style)
    guard computed == "currentcolor" else { return computed }
    return value(of: .color, in: style)
  }
}

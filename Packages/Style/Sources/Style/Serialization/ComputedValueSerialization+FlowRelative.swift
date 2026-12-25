import StyleOutput

extension ComputedValueSerialization {
  /// The resolved value of a flow-relative longhand, `inset-block-start` or `inline-size`:
  /// that of the physical longhand it maps to under the style's writing mode and direction
  /// (CSS Logical Properties 1, section 4). A flow-relative shorthand of two longhands,
  /// `margin-block` or `border-inline-color`, is its start and end, one value when they are
  /// equal. A color that is `currentcolor` resolves to the used color, `color` (CSSOM,
  /// section 9). Nil for any other name.
  public static func value(ofFlowRelative name: String, in style: ComputedStyle) -> String? {
    if let logical = LogicalProperty(name: name) {
      let physical = logical.physical(writingMode: style.writingMode, direction: style.direction)
      let value = value(of: physical, in: style)
      return value == "currentcolor" ? self.value(of: .color, in: style) : value
    }
    guard let longhands = ShorthandLonghandNames.pair(of: name) else { return nil }
    let values = longhands.compactMap { value(ofFlowRelative: $0, in: style) }
    guard values.count == 2 else { return nil }
    return values[0] == values[1] ? values[0] : values.joined(separator: " ")
  }
}

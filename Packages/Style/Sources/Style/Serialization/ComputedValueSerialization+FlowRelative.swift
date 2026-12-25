import StyleOutput

extension ComputedValueSerialization {
  /// The resolved value of a flow-relative longhand, `inset-block-start` or `inline-size`:
  /// that of the physical longhand it maps to under the style's writing mode and direction
  /// (CSS Logical Properties 1, section 4). Nil for any other name.
  public static func value(ofFlowRelative name: String, in style: ComputedStyle) -> String? {
    guard let logical = LogicalProperty(name: name) else { return nil }
    let physical = logical.physical(writingMode: style.writingMode, direction: style.direction)
    return value(of: physical, in: style)
  }
}

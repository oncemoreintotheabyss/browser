import StyleOutput

/// Margins, padding, and insets, physical and flow-relative, with their
/// shorthands.
///
/// CSS Box 4, sections 3 and 4; CSS Positioned Layout 3, section 3.1; CSS
/// Logical Properties 1, section 4.
enum SpacingProperties {
  /// `<length-percentage> | auto` (CSS Box 4, section 3.1).
  static let marginValue = ValueGrammar.lengthPercentageOrAuto

  /// `<length-percentage [0,∞]>` (CSS Box 4, section 4.1).
  static let paddingValue = ValueGrammar.nonNegativeLengthPercentage

  /// `auto | <length-percentage>` (CSS Positioned Layout 3, section 3.1).
  static let insetValue = ValueGrammar.lengthPercentageOrAuto

  static let margin = PropertyDefinition.sides(
    .marginTop, .marginRight, .marginBottom, .marginLeft, marginValue)
  static let padding = PropertyDefinition.sides(
    .paddingTop, .paddingRight, .paddingBottom, .paddingLeft, paddingValue)
  static let inset = PropertyDefinition.sides(.top, .right, .bottom, .left, insetValue)

  /// The two-value flow-relative shorthands: `margin-block`,
  /// `padding-inline`, `inset-block`, and so on. "The first value
  /// represents the start edge style, and the second value represents the
  /// end edge style. If only one value is given, it applies to both the
  /// start and end edges." (CSS Logical Properties 1, sections 4.2 to 4.4.)
  static func blockPair(
    _ property: @escaping @Sendable (LogicalSide) -> LogicalProperty,
    _ parse: @escaping @Sendable (inout ValueCursor) -> SpecifiedValue?
  ) -> PropertyDefinition {
    .pair(.logical(property(.blockStart)), .logical(property(.blockEnd)), parse)
  }

  static func inlinePair(
    _ property: @escaping @Sendable (LogicalSide) -> LogicalProperty,
    _ parse: @escaping @Sendable (inout ValueCursor) -> SpecifiedValue?
  ) -> PropertyDefinition {
    .pair(.logical(property(.inlineStart)), .logical(property(.inlineEnd)), parse)
  }
}

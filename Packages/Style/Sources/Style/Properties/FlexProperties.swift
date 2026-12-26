import StyleOutput

/// The flex properties of CSS Flexible Box Layout 1 (sections 5 and 7)
/// and the box alignment properties flex layout reads, CSS Box Alignment 3
/// (sections 5, 6, and 8), read by `AlignmentGrammar`.
enum FlexProperties {
  static let alignContent = PropertyDefinition.longhand(
    .alignContent, AlignmentGrammar.alignContent)

  static let alignItems = PropertyDefinition.longhand(.alignItems) { cursor in
    AlignmentGrammar.alignSelf(&cursor, allowsAuto: false)
  }

  static let alignSelf = PropertyDefinition.longhand(.alignSelf) { cursor in
    AlignmentGrammar.alignSelf(&cursor, allowsAuto: true)
  }

  static let columnGap = PropertyDefinition.longhand(.columnGap, gap)

  static let flexBasis = PropertyDefinition.longhand(.flexBasis, basis)

  static let flexDirection = PropertyDefinition.keyword(
    .flexDirection, ValueGrammar.keywords(of: FlexDirection.self))

  static let flexGrow = PropertyDefinition.longhand(.flexGrow) { cursor in
    cursor.consumeNumber(range: .nonNegative).map(SpecifiedValue.number)
  }

  static let flexShrink = PropertyDefinition.longhand(.flexShrink) { cursor in
    cursor.consumeNumber(range: .nonNegative).map(SpecifiedValue.number)
  }

  static let flexWrap = PropertyDefinition.keyword(
    .flexWrap, ValueGrammar.keywords(of: FlexWrap.self))

  static let justifyContent = PropertyDefinition.longhand(
    .justifyContent, AlignmentGrammar.justifyContent)

  static let order = PropertyDefinition.longhand(.order) { cursor in
    cursor.consumeInteger().map(SpecifiedValue.integer)
  }

  static let rowGap = PropertyDefinition.longhand(.rowGap, gap)

  /// `normal | <length-percentage [0,∞]>`.
  static func gap(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    ValueGrammar.keyword(&cursor, ["normal"]) ?? ValueGrammar.nonNegativeLengthPercentage(&cursor)
  }

  /// `content | <'width'>`.
  static func basis(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    ValueGrammar.keyword(&cursor, ["content"]) ?? ValueGrammar.preferredSize(&cursor)
  }
}

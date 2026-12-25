import StyleOutput

/// The flex properties of CSS Flexible Box Layout 1 (sections 5 and 7)
/// and the box alignment properties flex layout reads, CSS Box Alignment 3
/// (sections 5, 6, and 8). `safe` and `unsafe` are accepted and dropped:
/// overflow alignment is not done.
enum FlexProperties {
  static let alignContent = PropertyDefinition.longhand(.alignContent) { cursor in
    distribution(
      &cursor,
      [
        "center", "end", "flex-end", "flex-start", "normal", "space-around", "space-between",
        "space-evenly", "start", "stretch",
      ])
  }

  static let alignItems = PropertyDefinition.longhand(.alignItems) { cursor in
    alignment(&cursor, allowsAuto: false)
  }

  static let alignSelf = PropertyDefinition.longhand(.alignSelf) { cursor in
    alignment(&cursor, allowsAuto: true)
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

  static let justifyContent = PropertyDefinition.longhand(.justifyContent) { cursor in
    distribution(
      &cursor,
      [
        "center", "end", "flex-end", "flex-start", "left", "normal", "right", "space-around",
        "space-between", "space-evenly", "start", "stretch",
      ])
  }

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

  /// A content distribution or position keyword, after an optional
  /// `safe` or `unsafe` where a position may take one.
  private static func distribution(
    _ cursor: inout ValueCursor, _ keywords: Set<String>
  ) -> SpecifiedValue? {
    let hasOverflow = cursor.consumeKeyword("safe") || cursor.consumeKeyword("unsafe")
    guard let value = ValueGrammar.keyword(&cursor, keywords) else { return nil }
    let positions: Set<String> = [
      "center", "end", "flex-end", "flex-start", "left", "right", "self-end", "self-start", "start",
    ]
    if hasOverflow, case .keyword(let keyword) = value, !positions.contains(keyword) { return nil }
    return value
  }

  /// `align-items` and `align-self`: `first baseline` is `baseline`, and
  /// `last baseline` is the keyword `last baseline` (CSS Box Alignment 3,
  /// section 4.2).
  private static func alignment(_ cursor: inout ValueCursor, allowsAuto: Bool) -> SpecifiedValue? {
    if cursor.consumeKeyword("first") {
      return cursor.consumeKeyword("baseline") ? .keyword("baseline") : nil
    }
    if cursor.consumeKeyword("last") {
      return cursor.consumeKeyword("baseline") ? .keyword("last baseline") : nil
    }
    // `[ first | last ]? && baseline` lets the baseline come first.
    if cursor.consumeKeyword("baseline") {
      if cursor.consumeKeyword("last") { return .keyword("last baseline") }
      _ = cursor.consumeKeyword("first")
      return .keyword("baseline")
    }
    var keywords: Set<String> = [
      "baseline", "normal", "stretch",
    ]
    if allowsAuto { keywords.insert("auto") }
    if let value = ValueGrammar.keyword(&cursor, keywords) { return value }
    return distribution(
      &cursor,
      [
        "center", "end", "flex-end", "flex-start", "self-end", "self-start", "start",
      ])
  }
}

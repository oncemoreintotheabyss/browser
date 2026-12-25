import StyleOutput

/// The grid properties of CSS Grid Layout 2 (sections 7 and 8) and the
/// justification ones of CSS Box Alignment 3, section 6. Named lines and
/// areas, `auto-fill`, `auto-fit`, and `subgrid` are not covered yet.
enum GridProperties {
  static let gridAutoColumns = PropertyDefinition.longhand(
    .gridAutoColumns, GridTrackGrammar.autoTracks)
  static let gridAutoRows = PropertyDefinition.longhand(.gridAutoRows, GridTrackGrammar.autoTracks)

  /// `[ row | column ] || dense`.
  static let gridAutoFlow = PropertyDefinition.longhand(.gridAutoFlow) { cursor in
    var direction: String?
    var isDense = false
    while !cursor.isAtEnd {
      if direction == nil, let keyword = ValueGrammar.keyword(&cursor, ["column", "row"]),
        case .keyword(let name) = keyword
      {
        direction = name
      } else if !isDense, cursor.consumeKeyword("dense") {
        isDense = true
      } else {
        return nil
      }
    }
    guard direction != nil || isDense else { return nil }
    return .keyword((direction ?? "row") + (isDense ? " dense" : ""))
  }

  static let gridColumnEnd = PropertyDefinition.longhand(.gridColumnEnd, line)
  static let gridColumnStart = PropertyDefinition.longhand(.gridColumnStart, line)
  static let gridRowEnd = PropertyDefinition.longhand(.gridRowEnd, line)
  static let gridRowStart = PropertyDefinition.longhand(.gridRowStart, line)
  static let gridTemplateColumns = PropertyDefinition.longhand(
    .gridTemplateColumns, GridTrackGrammar.template)
  static let gridTemplateRows = PropertyDefinition.longhand(
    .gridTemplateRows, GridTrackGrammar.template)

  static let justifyItems = PropertyDefinition.longhand(.justifyItems) { cursor in
    justification(&cursor, allowsAuto: false)
  }

  static let justifySelf = PropertyDefinition.longhand(.justifySelf) { cursor in
    justification(&cursor, allowsAuto: true)
  }

  /// `auto | <integer [-∞,-1] | [1,∞]> | span <integer [1,∞]>`: section 8.3
  /// without names. `span` and the integer may come in either order.
  static func line(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if cursor.consumeKeyword("auto") { return .gridLine(.auto) }
    let isSpan = cursor.consumeKeyword("span")
    guard let number = cursor.consumeInteger() else { return nil }
    let isSpanAfter = !isSpan && cursor.consumeKeyword("span")
    if isSpan || isSpanAfter {
      return number >= 1 ? .gridLine(.span(number)) : nil
    }
    return number != 0 ? .gridLine(.line(number)) : nil
  }

  /// `justify-items` and `justify-self`: the alignment keywords, `left`
  /// and `right` taken as `start` and `end` (only horizontal writing is
  /// laid out, left to right), `legacy` (before or after its position) as
  /// `normal`, and `first baseline` as `baseline`.
  private static func justification(_ cursor: inout ValueCursor, allowsAuto: Bool)
    -> SpecifiedValue?
  {
    if !allowsAuto, cursor.attempt(legacy) != nil { return .keyword("normal") }
    if cursor.consumeKeyword("first") {
      return cursor.consumeKeyword("baseline") ? .keyword("baseline") : nil
    }
    if cursor.consumeKeyword("last") {
      return cursor.consumeKeyword("baseline") ? .keyword("last baseline") : nil
    }
    _ = cursor.consumeKeyword("safe") || cursor.consumeKeyword("unsafe")
    if cursor.consumeKeyword("left") { return .keyword("start") }
    if cursor.consumeKeyword("right") { return .keyword("end") }
    var keywords: Set<String> = [
      "baseline", "center", "end", "flex-end", "flex-start", "normal", "self-end", "self-start",
      "start", "stretch",
    ]
    if allowsAuto { keywords.insert("auto") }
    return ValueGrammar.keyword(&cursor, keywords)
  }

  /// `legacy && [ left | right | center ]?`, of `justify-items` only.
  private static func legacy(_ cursor: inout ValueCursor) -> Bool? {
    let isPositionFirst = legacyPosition(&cursor)
    guard cursor.consumeKeyword("legacy") else { return nil }
    if !isPositionFirst { _ = legacyPosition(&cursor) }
    return true
  }

  private static func legacyPosition(_ cursor: inout ValueCursor) -> Bool {
    cursor.consumeKeyword("left") || cursor.consumeKeyword("right")
      || cursor.consumeKeyword("center")
  }
}

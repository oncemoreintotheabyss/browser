import StyleOutput

/// The grid properties of CSS Grid Layout 2 (sections 7 and 8) and the
/// justification ones of CSS Box Alignment 3, section 6. `subgrid` and
/// `masonry` are not covered yet.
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
  static let gridTemplateAreas = PropertyDefinition.longhand(
    .gridTemplateAreas, GridTemplateAreasGrammar.value)
  static let gridTemplateColumns = PropertyDefinition.longhand(
    .gridTemplateColumns, GridTrackListGrammar.template)
  static let gridTemplateRows = PropertyDefinition.longhand(
    .gridTemplateRows, GridTrackListGrammar.template)

  static let justifyItems = PropertyDefinition.longhand(
    .justifyItems, AlignmentGrammar.justifyItems)

  static let justifySelf = PropertyDefinition.longhand(.justifySelf, AlignmentGrammar.justifySelf)

  /// `auto | <custom-ident> | [ <integer [-∞,-1] | [1,∞]> && <custom-ident>? ] |
  /// [ span && [ <integer [1,∞]> || <custom-ident> ] ]`: section 8.3. The parts
  /// may come in any order.
  static func line(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if cursor.consumeKeyword("auto") { return .gridLine(.auto) }
    var isSpan = false
    var number: Int?
    var name: String?
    // `span` comes before or after the number and the name, never between them.
    var partsBeforeSpan = 0
    while !cursor.isAtEnd {
      if !isSpan, cursor.consumeKeyword("span") {
        isSpan = true
        partsBeforeSpan = (number == nil ? 0 : 1) + (name == nil ? 0 : 1)
      } else if number == nil, let integer = cursor.consumeInteger() {
        number = integer
      } else if name == nil, let identifier = lineName(&cursor) {
        name = identifier
      } else {
        break
      }
    }
    if isSpan {
      let count = number ?? 1
      let parts = (number == nil ? 0 : 1) + (name == nil ? 0 : 1)
      guard count >= 1, parts > 0, partsBeforeSpan == 0 || partsBeforeSpan == parts else {
        return nil
      }
      return .gridLine(name.map { .namedSpan($0, count: count) } ?? .span(count))
    }
    if let number {
      guard number != 0 else { return nil }
      return .gridLine(name.map { .named($0, line: number) } ?? .line(number))
    }
    return name.map { .gridLine(.named($0, line: nil)) }
  }

  /// A `<custom-ident>` naming a line: not `span`, `auto`, a CSS-wide keyword, or `default`
  /// (CSS Values 4, section 4.2). Names are case-sensitive.
  static func lineName(_ cursor: inout ValueCursor) -> String? {
    guard case .identifier(let identifier) = cursor.next?.tokenKind else { return nil }
    let lowercased = identifier.asciiLowercased()
    let isReserved = ["auto", "default", "span"].contains(lowercased)
    guard !isReserved, CSSWideKeyword(rawValue: lowercased) == nil else { return nil }
    _ = cursor.consume()
    return identifier
  }
}

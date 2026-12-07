import StyleOutput

/// `text-decoration-line`, `-style`, `-color`, `-thickness`,
/// `text-underline-offset`, and the `text-decoration` shorthand: CSS Text
/// Decoration 3, section 2, and 4, sections 2 and 4.
///
/// `text-decoration-thickness` and `text-underline-offset` percentages
/// refer to 1em and are resolved to lengths when computed.
enum TextDecorationProperties {
  static let textDecorationColor = PropertyDefinition.longhand(
    .textDecorationColor, ValueGrammar.color)
  static let textDecorationLine = PropertyDefinition.longhand(.textDecorationLine, line)
  static let textDecorationStyle = PropertyDefinition.longhand(.textDecorationStyle, style)
  static let textDecorationThickness = PropertyDefinition.longhand(
    .textDecorationThickness, thickness)
  static let textUnderlineOffset = PropertyDefinition.longhand(
    .textUnderlineOffset, ValueGrammar.lengthPercentageOrAuto)

  /// `text-decoration`: `<'text-decoration-line'> || <'text-decoration-thickness'>
  /// || <'text-decoration-style'> || <'text-decoration-color'>`, each at most
  /// once, at least one; omitted ones are set to their initial values.
  static let textDecoration = PropertyDefinition(
    longhands: [
      .physical(.textDecorationLine), .physical(.textDecorationThickness),
      .physical(.textDecorationStyle), .physical(.textDecorationColor),
    ],
    parse: shorthand
  )

  /// `none | [ underline || overline || line-through || blink ]`.
  static func line(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if cursor.consumeKeyword("none") { return .keyword("none") }
    var line = TextDecorationLine()
    while let keyword = cursor.nextKeyword {
      switch keyword {
      case "blink" where !line.blink: line.blink = true
      case "line-through" where !line.lineThrough: line.lineThrough = true
      case "overline" where !line.overline: line.overline = true
      case "underline" where !line.underline: line.underline = true
      default: return line.isNone ? nil : .textDecorationLine(line)
      }
      _ = cursor.consume()
    }
    return line.isNone ? nil : .textDecorationLine(line)
  }

  static func style(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    ValueGrammar.keyword(&cursor, ValueGrammar.keywords(of: TextDecorationStyle.self))
  }

  /// `auto | from-font | <length-percentage>`.
  static func thickness(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    ValueGrammar.keyword(&cursor, ["auto", "from-font"])
      ?? ValueGrammar.lengthPercentage(&cursor)
  }

  private static func shorthand(_ cursor: inout ValueCursor) -> [DeclaredValue]? {
    var parts: [SpecifiedValue?] = [nil, nil, nil, nil]
    let parsers: [(inout ValueCursor) -> SpecifiedValue?] = [
      line, thickness, style, ValueGrammar.color,
    ]
    while !cursor.isAtEnd {
      var matched = false
      for index in parsers.indices where parts[index] == nil {
        guard let value = cursor.attempt(parsers[index]) else { continue }
        parts[index] = value
        matched = true
        break
      }
      guard matched else { return nil }
    }
    guard parts.contains(where: { $0 != nil }) else { return nil }
    return parts.map { $0.map(DeclaredValue.specified) ?? .cssWide(.initial) }
  }
}

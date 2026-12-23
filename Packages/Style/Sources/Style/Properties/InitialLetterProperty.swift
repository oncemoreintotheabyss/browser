import StyleOutput

/// `initial-letter`: `normal | <number [1,∞]> <integer [1,∞]> | <number
/// [1,∞]> && [ drop | raise ]?`, [CSS Inline 3, section
/// 7.2](https://drafts.csswg.org/css-inline-3/#sizing-drop-initials).
/// `raise` is a sink of 1 and `drop`, also when the sink is left out, the
/// size floored, so the specified value is already the computed one. A
/// written number or integer below 1 is invalid and a math function's is
/// clamped to 1. Nothing lays out initial letters yet; it is computed for
/// `getComputedStyle()`.
enum InitialLetterProperty {
  static let definition = PropertyDefinition.longhand(.initialLetter) { cursor in
    if cursor.consumeKeyword("normal") { return .initialLetter(.normal) }
    let keywordFirst = sinkKeyword(&cursor)
    guard let size = size(&cursor) else { return nil }
    if let keywordFirst { return letter(size: size, keyword: keywordFirst) }
    if cursor.isAtEnd { return letter(size: size, keyword: "drop") }
    if let keyword = sinkKeyword(&cursor) { return letter(size: size, keyword: keyword) }
    guard case .integer(let sink) = ValueGrammar.integer(&cursor, atLeast: 1) else { return nil }
    return .initialLetter(.letter(size: size, sink: sink))
  }

  /// `<number [1,∞]>`.
  private static func size(_ cursor: inout ValueCursor) -> Double? {
    let isLiteral = if case .number = cursor.next?.tokenKind { true } else { false }
    guard let size = cursor.consumeNumber() else { return nil }
    if size >= 1 { return size }
    return isLiteral ? nil : 1
  }

  private static func sinkKeyword(_ cursor: inout ValueCursor) -> String? {
    guard case .keyword(let keyword) = ValueGrammar.keyword(&cursor, ["drop", "raise"])
    else { return nil }
    return keyword
  }

  private static func letter(size: Double, keyword: String) -> SpecifiedValue {
    let sink = keyword == "raise" ? 1 : Int(min(size.rounded(.down), Double(Int32.max)))
    return .initialLetter(.letter(size: size, sink: sink))
  }
}

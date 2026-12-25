import StyleOutput

/// The `white-space` shorthand: CSS Text 4, section 3.
///
/// `normal | pre | pre-wrap | pre-line | <'white-space-collapse'> ||
/// <'text-wrap-mode'> || <'white-space-trim'>`, with the special keywords
/// mapped by the section's table and setting `white-space-trim` to `none`.
/// A longhand left out is set to its initial value.
enum WhiteSpaceShorthand {
  /// The section's table: each special keyword's `white-space-collapse`
  /// and `text-wrap-mode`.
  static let specialKeywords: [String: (collapse: String, wrap: String)] = [
    "normal": ("collapse", "wrap"),
    "pre": ("preserve", "nowrap"),
    "pre-line": ("preserve-breaks", "wrap"),
    "pre-wrap": ("preserve", "wrap"),
  ]

  static let definition = PropertyDefinition(
    longhands: [
      .physical(.whiteSpaceCollapse), .physical(.textWrapMode), .physical(.whiteSpaceTrim),
    ]
  ) { cursor in
    if let keyword = cursor.nextKeyword, let pair = specialKeywords[keyword] {
      _ = cursor.consume()
      return [
        .specified(.keyword(pair.collapse)), .specified(.keyword(pair.wrap)),
        .specified(.keyword("none")),
      ]
    }
    var collapse: SpecifiedValue?
    var wrap: SpecifiedValue?
    var trim = WhiteSpaceTrim.none
    while !cursor.isAtEnd {
      if collapse == nil,
        let value = ValueGrammar.keyword(
          &cursor, ValueGrammar.keywords(of: WhiteSpaceCollapse.self))
      {
        collapse = value
      } else if wrap == nil,
        let value = ValueGrammar.keyword(&cursor, ValueGrammar.keywords(of: TextWrapMode.self))
      {
        wrap = value
      } else if WhiteSpaceTrimProperty.consumeKeyword(&cursor, into: &trim) {
        continue
      } else {
        return nil
      }
    }
    guard collapse != nil || wrap != nil || !trim.isNone else { return nil }
    return [
      .specified(collapse ?? .keyword(WhiteSpaceCollapse.collapse.rawValue)),
      .specified(wrap ?? .keyword(TextWrapMode.wrap.rawValue)),
      .specified(WhiteSpaceTrimProperty.value(of: trim)),
    ]
  }
}

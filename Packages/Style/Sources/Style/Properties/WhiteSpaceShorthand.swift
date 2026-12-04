import StyleOutput

/// The `white-space` shorthand: CSS Text 4, section 3.
///
/// `normal | pre | pre-wrap | pre-line | <'white-space-collapse'> ||
/// <'text-wrap-mode'> || <'white-space-trim'>`, with the special keywords
/// mapped by the section's table. `white-space-trim` is matched and
/// dropped, since `StyleOutput` has no such property.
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
    longhands: [.physical(.whiteSpaceCollapse), .physical(.textWrapMode)]
  ) { cursor in
    if let keyword = cursor.nextKeyword, let pair = specialKeywords[keyword] {
      _ = cursor.consume()
      return [.specified(.keyword(pair.collapse)), .specified(.keyword(pair.wrap))]
    }
    var collapse: SpecifiedValue?
    var wrap: SpecifiedValue?
    var trims = Set<String>()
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
      } else if let trim = cursor.nextKeyword,
        ["discard-after", "discard-before", "discard-inner"].contains(trim),
        !trims.contains(trim)
      {
        _ = cursor.consume()
        trims.insert(trim)
      } else {
        return nil
      }
    }
    guard collapse != nil || wrap != nil || !trims.isEmpty else { return nil }
    return [collapse, wrap].map { $0.map(DeclaredValue.specified) ?? .cssWide(.initial) }
  }
}

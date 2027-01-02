import StyleOutput

/// `color`, text layout, white space, and writing mode properties.
enum TextProperties {
  /// CSS Color 4, section 3.2.
  static let color = PropertyDefinition.longhand(.color, ValueGrammar.color)

  /// CSS Writing Modes 4, section 2.1.
  static let direction = PropertyDefinition.keyword(
    .direction, ValueGrammar.keywords(of: Direction.self))

  /// CSS Text 4, section 8.2: `normal | <length-percentage>`.
  static let letterSpacing = PropertyDefinition.longhand(.letterSpacing, spacing)

  /// CSS Text 3, section 5.3.
  static let lineBreak = PropertyDefinition.keyword(
    .lineBreak, ValueGrammar.keywords(of: LineBreak.self))

  /// CSS Text 3, section 4.2: `<number [0,∞]> | <length [0,∞]>`.
  static let tabSize = PropertyDefinition.longhand(.tabSize) { cursor in
    if let spaces = cursor.attempt({ $0.consumeNumber(range: .nonNegative) }) {
      return .number(spaces)
    }
    return cursor.consumeLength(allowsPercentage: false, range: .nonNegative)
      .map(SpecifiedValue.length)
  }

  /// CSS Text 4, section 8.1: `normal | <length-percentage>`.
  static let wordSpacing = PropertyDefinition.longhand(.wordSpacing, spacing)

  /// The grammar `letter-spacing` and `word-spacing` share.
  private static func spacing(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if cursor.consumeKeyword("normal") { return .keyword("normal") }
    return ValueGrammar.lengthPercentage(&cursor)
  }

  /// CSS Text 4, section 6.4. `word-wrap` is its legacy name alias.
  static let overflowWrap = PropertyDefinition.keyword(
    .overflowWrap, ValueGrammar.keywords(of: OverflowWrap.self))

  /// CSS Text 3, section 7.1: `start | end | left | right | center |
  /// justify | match-parent`, and `justify-all`, which sets
  /// `text-align-all` to `justify` and is kept as `justify`.
  /// `match-parent` is resolved when computed.
  static let textAlign = PropertyDefinition.longhand(.textAlign) { cursor in
    if cursor.consumeKeyword("justify-all") { return .keyword("justify") }
    return ValueGrammar.keyword(
      &cursor, ValueGrammar.keywords(of: TextAlign.self).union(["match-parent"]))
  }

  /// CSS Text 3, section 6.3: `auto | start | end | left | right | center |
  /// justify | match-parent`. `match-parent` is resolved when computed.
  static let textAlignLast = PropertyDefinition.keyword(
    .textAlignLast, ValueGrammar.keywords(of: TextAlignLast.self).union(["match-parent"]))

  /// `text-transform`: `none`, `math-auto`, or a case, `full-width`, and
  /// `full-size-kana` in any order (CSS Text 4, section 2.1).
  static let textTransform = PropertyDefinition.longhand(.textTransform) { cursor in
    FontVariantProperties.keywordSet(&cursor, initial: "none") {
      TextTransform(keywords: $0)?.keywords
    }
  }

  /// CSS Text 4, section 5.1.
  static let textWrapMode = PropertyDefinition.keyword(
    .textWrapMode, ValueGrammar.keywords(of: TextWrapMode.self))

  /// `text-wrap-style`: `auto | balance | stable | pretty | avoid-orphans`.
  static let textWrapStyle = PropertyDefinition.keyword(
    .textWrapStyle, ValueGrammar.keywords(of: TextWrapStyle.self))

  /// `text-wrap`: `<'text-wrap-mode'> || <'text-wrap-style'>` (CSS Text 4,
  /// section 5.5). A longhand left out is set to its initial value.
  static let textWrap = PropertyDefinition(
    longhands: [.physical(.textWrapMode), .physical(.textWrapStyle)]
  ) { cursor in
    var mode: SpecifiedValue?
    var wrapStyle: SpecifiedValue?
    while !cursor.isAtEnd {
      if mode == nil,
        let value = ValueGrammar.keyword(&cursor, ValueGrammar.keywords(of: TextWrapMode.self))
      {
        mode = value
      } else if wrapStyle == nil,
        let value = ValueGrammar.keyword(&cursor, ValueGrammar.keywords(of: TextWrapStyle.self))
      {
        wrapStyle = value
      } else {
        return nil
      }
    }
    guard mode != nil || wrapStyle != nil else { return nil }
    return [
      .specified(mode ?? .keyword(TextWrapMode.wrap.rawValue)),
      .specified(wrapStyle ?? .keyword(TextWrapStyle.auto.rawValue)),
    ]
  }

  /// CSS Text 4, section 4.1.
  static let whiteSpaceCollapse = PropertyDefinition.keyword(
    .whiteSpaceCollapse, ValueGrammar.keywords(of: WhiteSpaceCollapse.self))

  /// CSS Text 4, section 6.1: `normal | break-all | keep-all`.
  /// `break-word`, kept for compatibility, is treated as `normal`: its
  /// other effect, on `overflow-wrap`, cannot be expressed here.
  static let wordBreak = PropertyDefinition.longhand(.wordBreak) { cursor in
    if cursor.consumeKeyword("break-word") { return .keyword("normal") }
    return ValueGrammar.keyword(&cursor, ValueGrammar.keywords(of: WordBreak.self))
  }

  /// CSS Writing Modes 4, section 3.1.
  static let writingMode = PropertyDefinition.keyword(
    .writingMode, ValueGrammar.keywords(of: WritingMode.self))
}

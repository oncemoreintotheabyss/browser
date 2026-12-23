import StyleOutput

/// `hyphenate-limit-lines`: `no-limit | <integer>`, [CSS Text 4, section
/// 6.3.5](https://drafts.csswg.org/css-text-4/#hyphenate-line-limits). Nothing
/// hyphenates yet; it is computed for `getComputedStyle()`.
enum HyphenateLimitLinesProperty {
  static let definition = PropertyDefinition.longhand(.hyphenateLimitLines) { cursor in
    ValueGrammar.keyword(&cursor, ["no-limit"])
      ?? cursor.consumeInteger().map(SpecifiedValue.integer)
  }
}

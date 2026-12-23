import StyleOutput

/// `max-lines`: `none | <integer [1,∞]>`, [CSS Overflow 4, section
/// 5.3](https://drafts.csswg.org/css-overflow-4/#max-lines). Nothing fragments
/// yet; it is computed for `getComputedStyle()`.
enum MaxLinesProperty {
  static let definition = PropertyDefinition.longhand(.maxLines) { cursor in
    ValueGrammar.keyword(&cursor, ["none"]) ?? ValueGrammar.integer(&cursor, atLeast: 1)
  }
}

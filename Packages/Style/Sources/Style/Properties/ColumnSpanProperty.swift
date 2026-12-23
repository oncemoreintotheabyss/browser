import StyleOutput

/// `column-span`: `none | all | <integer [1,∞]>`, [CSS Multi-column Layout 2,
/// section 6.1](https://drafts.csswg.org/css-multicol-2/#column-span). Nothing lays
/// out columns yet; it is computed for `getComputedStyle()`.
enum ColumnSpanProperty {
  static let definition = PropertyDefinition.longhand(.columnSpan) { cursor in
    ValueGrammar.keyword(&cursor, ["all", "none"]) ?? ValueGrammar.integer(&cursor, atLeast: 1)
  }
}

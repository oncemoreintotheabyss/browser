import StyleOutput

/// `white-space-trim`: `none | discard-before || discard-after || discard-inner`,
/// [CSS Text 4](https://drafts.csswg.org/css-text-4/#white-space-trim). Nothing trims
/// white space yet; it is computed for `getComputedStyle()`.
enum WhiteSpaceTrimProperty {
  static let definition = PropertyDefinition.longhand(.whiteSpaceTrim) { cursor in
    if cursor.consumeKeyword("none") { return .keyword("none") }
    var trim = WhiteSpaceTrim.none
    while consumeKeyword(&cursor, into: &trim) {}
    return trim.isNone ? nil : value(of: trim)
  }

  /// Takes the next keyword into `trim` when it is one of the three it does not have yet.
  static func consumeKeyword(_ cursor: inout ValueCursor, into trim: inout WhiteSpaceTrim)
    -> Bool
  {
    switch cursor.nextKeyword {
    case "discard-after" where !trim.discardAfter: trim.discardAfter = true
    case "discard-before" where !trim.discardBefore: trim.discardBefore = true
    case "discard-inner" where !trim.discardInner: trim.discardInner = true
    default: return false
    }
    _ = cursor.consume()
    return true
  }

  /// The specified value of a trim: `none` as its keyword.
  static func value(of trim: WhiteSpaceTrim) -> SpecifiedValue {
    trim.isNone ? .keyword("none") : .whiteSpaceTrim(trim)
  }
}

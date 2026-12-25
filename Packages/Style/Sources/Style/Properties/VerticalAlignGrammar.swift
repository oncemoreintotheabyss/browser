import StyleOutput

/// `vertical-align` as the shorthand of CSS Inline 3, section 4.2:
/// `[ first | last ] || <'alignment-baseline'> || <'baseline-shift'>`.
///
/// Until its longhands are in `StyleOutput`, the value is one of CSS 2's (section 10.8.1), the
/// part that moves the box most: a shift other than zero, else the alignment. The baseline
/// source is matched and dropped; `alphabetic` and `mathematical` are `baseline`, `central` and
/// `center` are `middle`, and `ideographic` is `text-bottom`.
enum VerticalAlignGrammar {
  /// The values of `alignment-baseline`, CSS Inline 3, section 4.3.
  static let alignmentKeywords: Set<String> = [
    "alphabetic", "baseline", "central", "ideographic", "mathematical", "middle", "text-bottom",
    "text-top",
  ]

  /// The keywords of `baseline-shift`, CSS Inline 3, section 4.4.
  static let shiftKeywords: Set<String> = ["bottom", "center", "sub", "super", "top"]

  static func value(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    var hasSource = false
    var alignment: String?
    var shift: SpecifiedValue?
    while let next = part(&cursor) {
      switch next {
      case .source where !hasSource: hasSource = true
      case .alignment(let keyword) where alignment == nil: alignment = keyword
      case .shift(let value) where shift == nil: shift = value
      default: return nil
      }
    }
    guard hasSource || alignment != nil || shift != nil else { return nil }
    if let shift, !isZero(shift) { return shift }
    return .keyword(cssTwoKeyword(alignment ?? "baseline"))
  }

  private enum Part {
    case alignment(String)
    case shift(SpecifiedValue)
    case source
  }

  private static func part(_ cursor: inout ValueCursor) -> Part? {
    if cursor.consumeKeyword("first") || cursor.consumeKeyword("last") { return .source }
    if case .keyword(let keyword)? = ValueGrammar.keyword(&cursor, alignmentKeywords) {
      return .alignment(keyword)
    }
    if case .keyword(let keyword)? = ValueGrammar.keyword(&cursor, shiftKeywords) {
      return .shift(.keyword(keyword == "center" ? "middle" : keyword))
    }
    return ValueGrammar.lengthPercentage(&cursor).map(Part.shift)
  }

  /// Whether a shift is a zero written as a number, which moves nothing.
  private static func isZero(_ shift: SpecifiedValue) -> Bool {
    guard case .length(let length) = shift else { return false }
    return length.calculations.isEmpty && length.terms.allSatisfy { $0.value == 0 }
      && (length.percentage ?? 0) == 0
  }

  private static func cssTwoKeyword(_ alignment: String) -> String {
    switch alignment {
    case "alphabetic", "mathematical": "baseline"
    case "central": "middle"
    case "ideographic": "text-bottom"
    default: alignment
    }
  }
}

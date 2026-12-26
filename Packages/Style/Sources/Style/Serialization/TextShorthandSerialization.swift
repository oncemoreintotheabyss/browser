import StyleOutput

/// The text shorthands `white-space`, `text-wrap`, `text-decoration`, and `vertical-align`,
/// and the `word-wrap` alias of
/// `overflow-wrap`, from their longhands, as `getComputedStyle()` resolves them (CSSOM,
/// section 9; CSS Text 4, sections 3 and 6).
enum TextShorthandSerialization {
  /// The shorthand's value, or nil for any other name.
  static func shorthandValue(of name: String, in style: ComputedStyle) -> String? {
    switch name {
    case "text-decoration": textDecoration(style)
    case "text-wrap": textWrap(style.textWrapMode, style.textWrapStyle)
    case "vertical-align": verticalAlign(style)
    case "white-space":
      whiteSpace(style.whiteSpaceCollapse, style.textWrapMode, style.whiteSpaceTrim)
    case "word-wrap": style.overflowWrap.rawValue
    default: nil
    }
  }

  /// `text-wrap` or `white-space` from its longhands' specified keywords, in the order of
  /// their longhands, written as the computed value is; nil when one is not a keyword of its
  /// longhand.
  static func shorthandValue(of name: String, keywords: [String]) -> String? {
    switch (name, keywords.count) {
    case ("text-wrap", 2):
      guard let mode = TextWrapMode(rawValue: keywords[0]),
        let wrapStyle = TextWrapStyle(rawValue: keywords[1])
      else { return nil }
      return textWrap(mode, wrapStyle)
    case ("white-space", 3):
      guard let collapse = WhiteSpaceCollapse(rawValue: keywords[0]),
        let mode = TextWrapMode(rawValue: keywords[1]),
        let trim = whiteSpaceTrim(keywords[2])
      else { return nil }
      return whiteSpace(collapse, mode, trim)
    default:
      return nil
    }
  }

  /// A `white-space-trim` from its serialization.
  private static func whiteSpaceTrim(_ text: String) -> WhiteSpaceTrim? {
    var trim = WhiteSpaceTrim.none
    guard text != "none" else { return trim }
    for keyword in text.split(separator: " ") {
      switch keyword {
      case "discard-after": trim.discardAfter = true
      case "discard-before": trim.discardBefore = true
      case "discard-inner": trim.discardInner = true
      default: return nil
      }
    }
    return trim
  }

  /// `white-space-trim`: `none`, or its keywords in the grammar's order.
  static func whiteSpaceTrim(_ trim: WhiteSpaceTrim) -> String {
    trim.isNone ? "none" : trim.keywords.joined(separator: " ")
  }

  /// The longhands that are not at their initial values, or the mode alone when both are.
  /// `text-decoration`: its line, style, thickness, and color, each left out at its initial
  /// value (a color of `currentcolor`), as browsers write it; `none` when all are.
  private static func textDecoration(_ style: ComputedStyle) -> String {
    let longhands: [StyleProperty] = [
      .textDecorationLine, .textDecorationStyle, .textDecorationThickness, .textDecorationColor,
    ]
    return changedLonghands(longhands, in: style) ?? "none"
  }

  /// `vertical-align`: its baseline source, alignment, and shift, each left out at its initial
  /// value, as browsers write it; `baseline` when all are.
  private static func verticalAlign(_ style: ComputedStyle) -> String {
    changedLonghands([.baselineSource, .alignmentBaseline, .baselineShift], in: style)
      ?? "baseline"
  }

  /// The values of the longhands not at their initial values, or nil when all are.
  private static func changedLonghands(_ longhands: [StyleProperty], in style: ComputedStyle)
    -> String?
  {
    let initial = ComputedStyle.initial
    let parts = longhands.compactMap { longhand in
      let value = ComputedValueSerialization.value(of: longhand, in: style)
      return value == ComputedValueSerialization.value(of: longhand, in: initial) ? nil : value
    }
    return parts.isEmpty ? nil : parts.joined(separator: " ")
  }

  private static func textWrap(_ mode: TextWrapMode, _ wrapStyle: TextWrapStyle) -> String {
    switch (mode, wrapStyle) {
    case (_, .auto): mode.rawValue
    case (.wrap, _): wrapStyle.rawValue
    default: "\(mode.rawValue) \(wrapStyle.rawValue)"
    }
  }

  /// The keyword of `white-space` that sets the longhands, which none does with a trim, or
  /// else the longhands that are not at their initial values.
  private static func whiteSpace(
    _ collapse: WhiteSpaceCollapse, _ mode: TextWrapMode, _ trim: WhiteSpaceTrim
  ) -> String {
    guard !trim.isNone else { return whiteSpace(collapse, mode) }
    let collapseKeyword = collapse == .collapse ? nil : collapse.rawValue
    let modeKeyword = mode == .wrap ? nil : mode.rawValue
    return ([collapseKeyword, modeKeyword].compactMap(\.self) + trim.keywords)
      .joined(separator: " ")
  }

  /// The keyword of `white-space` that sets both longhands, or else the longhands that are
  /// not at their initial values.
  private static func whiteSpace(_ collapse: WhiteSpaceCollapse, _ mode: TextWrapMode) -> String {
    switch (collapse, mode) {
    case (.breakSpaces, .wrap): return "break-spaces"
    case (.collapse, .noWrap): return "nowrap"
    case (.collapse, .wrap): return "normal"
    case (.preserve, .noWrap): return "pre"
    case (.preserve, .wrap): return "pre-wrap"
    case (.preserveBreaks, .wrap): return "pre-line"
    case (_, .wrap): return collapse.rawValue
    default: return "\(collapse.rawValue) \(mode.rawValue)"
    }
  }
}

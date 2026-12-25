import StyleOutput

/// The text shorthands `white-space` and `text-wrap`, and the `word-wrap` alias of
/// `overflow-wrap`, from their longhands, as `getComputedStyle()` resolves them (CSSOM,
/// section 9; CSS Text 4, sections 3 and 6).
enum TextShorthandSerialization {
  /// The shorthand's value, or nil for any other name.
  static func shorthandValue(of name: String, in style: ComputedStyle) -> String? {
    switch name {
    case "text-wrap": textWrap(style.textWrapMode, style.textWrapStyle)
    case "white-space":
      whiteSpace(style.whiteSpaceCollapse, style.textWrapMode, style.whiteSpaceTrim)
    case "word-wrap": style.overflowWrap.rawValue
    default: nil
    }
  }

  /// `white-space-trim`: `none`, or its keywords in the grammar's order.
  static func whiteSpaceTrim(_ trim: WhiteSpaceTrim) -> String {
    trim.isNone ? "none" : trim.keywords.joined(separator: " ")
  }

  /// The longhands that are not at their initial values, or the mode alone when both are.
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

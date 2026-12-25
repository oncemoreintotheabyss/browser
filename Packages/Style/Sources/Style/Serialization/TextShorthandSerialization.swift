import StyleOutput

/// The text shorthands `white-space` and `text-wrap`, and the `word-wrap` alias of
/// `overflow-wrap`, from their longhands, as `getComputedStyle()` resolves them (CSSOM,
/// section 9; CSS Text 4, sections 3 and 6).
enum TextShorthandSerialization {
  /// The shorthand's value, or nil for any other name.
  static func shorthandValue(of name: String, in style: ComputedStyle) -> String? {
    switch name {
    case "text-wrap": style.textWrapMode.rawValue
    case "white-space": whiteSpace(style.whiteSpaceCollapse, style.textWrapMode)
    case "word-wrap": style.overflowWrap.rawValue
    default: nil
    }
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

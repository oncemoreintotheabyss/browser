import StyleOutput

/// The properties that say how text is spaced, broken, and wrapped, as CSS
/// text.
enum TextSerialization {
  /// The value of one of them, or nil for any other property.
  static func value(of property: StyleProperty, in style: ComputedStyle) -> String? {
    switch property {
    case .letterSpacing:
      // `normal` computes to zero (CSS Text 4, section 8.2), which engines give as `normal`.
      style.letterSpacing == 0 ? "normal" : ComputedValueSerialization.pixels(style.letterSpacing)
    case .lineBreak: style.lineBreak.rawValue
    case .overflowWrap: style.overflowWrap.rawValue
    case .textAlign: style.textAlign.rawValue
    case .textAlignLast: style.textAlignLast.rawValue
    case .textJustify: style.textJustify.rawValue
    case .textIndent:
      ([ComputedValueSerialization.lengthPercentage(style.textIndent.amount)]
        + style.textIndent.keywords).joined(separator: " ")
    case .textOverflow: TextOverflowProperty.serialized(style.textOverflow)
    case .textSizeAdjust: textSizeAdjust(style.textSizeAdjust)
    case .textTransform:
      style.textTransform == .none ? "none" : style.textTransform.keywords.joined(separator: " ")
    case .textWrapMode: style.textWrapMode.rawValue
    case .textWrapStyle: style.textWrapStyle.rawValue
    case .whiteSpaceCollapse: style.whiteSpaceCollapse.rawValue
    case .whiteSpaceTrim: TextShorthandSerialization.whiteSpaceTrim(style.whiteSpaceTrim)
    case .wordBreak: style.wordBreak.rawValue
    case .wordSpacing: ComputedValueSerialization.pixels(style.wordSpacing)
    default: nil
    }
  }

  /// `auto`, `none`, or a percentage, as specified.
  private static func textSizeAdjust(_ value: TextSizeAdjust) -> String {
    switch value {
    case .auto: "auto"
    case .none: "none"
    case .percent(let percent): ComputedValueSerialization.number(percent) + "%"
    }
  }
}

import StyleOutput
import Typesetting

/// A style's `letter-spacing`, `word-spacing`, `tab-size`, and
/// `line-break`, for Typesetting, which applies them: CSS Text 3, sections
/// 4.2 and 5.3, and CSS Text 4, sections 8.1 and 8.2.
enum TextSpacing {
  /// A span of text with the style's font and spacing.
  static func span(_ text: String, style: ComputedStyle) -> TextSpan {
    var span = TextSpan(text: text, font: StyledTextMeasurer.fontRequest(for: style))
    span.letterSpacing = style.letterSpacing
    span.wordSpacing = style.wordSpacing
    span.tabSize = tabSize(style)
    return span
  }

  static func tabSize(_ style: ComputedStyle) -> Typesetting.TabSize {
    switch style.tabSize {
    case .length(let pixels): .length(pixels)
    case .number(let spaces): .spaces(spaces)
    }
  }

  static func lineBreak(_ style: ComputedStyle) -> Typesetting.LineBreak {
    switch style.lineBreak {
    case .anywhere: .anywhere
    case .auto: .auto
    case .loose: .loose
    case .normal: .normal
    case .strict: .strict
    }
  }
}

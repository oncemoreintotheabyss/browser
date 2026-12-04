import StyleOutput
import Typesetting

/// The vertical metrics of a style's first available font, in CSS pixels.
///
/// [CSS 2, section 10.8.1](https://drafts.csswg.org/css2/#leading): "we use
/// A to mean that height (for a given font at a given size) and D the
/// depth."
struct FontExtents: Sendable, Hashable {
  /// A: the height above the baseline.
  var ascent: Double

  /// D: the depth below the baseline, as a positive number.
  var descent: Double

  /// The extra space the font asks for between lines.
  var lineGap: Double

  /// The height of a lowercase x above the baseline, for
  /// `vertical-align: middle`.
  var xHeight: Double

  /// What `line-height: normal` comes to: ascent, descent, and line gap.
  var normalLineHeight: Double { ascent + descent + lineGap }
}

/// What Layout asks of text, in terms of computed styles: how tall a style's
/// font is and how wide a string is in it. It asks Typesetting's measurer.
///
/// Layout segments text and breaks lines itself (see "Layout measures words
/// through Typesetting" in AGENT.md), so it only needs Typesetting to
/// measure one run of text at a time: a one-span paragraph under
/// `white-space: pre`, so nothing in it collapses, wraps, or hangs.
struct StyledTextMeasurer: Sendable {
  let measurer: any TextMeasuring

  /// The extents of the first available font of `style`.
  ///
  /// When Typesetting resolves no font at all, the extents are those of an
  /// em box sitting on the baseline the way Ahem's does, so a line still
  /// has height.
  func extents(of style: ComputedStyle) -> FontExtents {
    guard let metrics = measurer.metrics(of: Self.fontRequest(for: style)) else {
      let size = style.fontSize
      return FontExtents(ascent: 0.8 * size, descent: 0.2 * size, lineGap: 0, xHeight: 0.5 * size)
    }
    return FontExtents(
      ascent: metrics.ascent,
      descent: metrics.descent,
      lineGap: metrics.lineGap,
      xHeight: metrics.xHeight
    )
  }

  /// The advance width of `text` set in `style`'s font, on one line. The
  /// text holds no line feeds or tabs.
  func width(of text: String, in style: ComputedStyle) -> Double {
    guard !text.isEmpty else { return 0 }
    let paragraph = Paragraph(
      text: text,
      font: Self.fontRequest(for: style),
      style: ParagraphStyle(direction: .leftToRight, whiteSpace: .pre)
    )
    return measurer.lines(of: paragraph, availableWidth: .infinity).reduce(0) {
      $0 + $1.width + $1.trailingWhitespaceWidth
    }
  }

  /// The font a computed style asks for. The two packages spell the same
  /// CSS values: `font-family`, `font-weight`, `font-style`,
  /// `font-stretch`, `font-size`.
  static func fontRequest(for style: ComputedStyle) -> FontRequest {
    FontRequest(
      families: style.fontFamily.map(fontFamily),
      weight: style.fontWeight,
      style: fontStyle(style.fontStyle),
      stretch: style.fontStretch,
      size: style.fontSize
    )
  }

  private static func fontFamily(_ family: StyleOutput.FontFamily) -> Typesetting.FontFamily {
    switch family {
    case .generic(let generic):
      Typesetting.GenericFontFamily(rawValue: generic.rawValue).map { .generic($0) }
        ?? .generic(.serif)
    case .named(let name):
      .named(name)
    }
  }

  private static func fontStyle(_ style: StyleOutput.FontStyle) -> Typesetting.FontStyle {
    switch style {
    case .italic: .italic
    case .normal: .normal
    case .oblique: .oblique
    }
  }
}

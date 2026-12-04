import StyleOutput
import Synchronization
import Typesetting

/// The font metrics of computed styles' first available fonts, measured by
/// `Typesetting` and remembered by font.
///
/// CSS Values 4, section 6.1.1: `ex` is the x-height, `cap` the cap
/// height, `ch` the advance of "0" (U+0030), and `ic` the advance of "水"
/// (U+6C34), each "of the first available font"; `lh` needs `line-height:
/// normal` as a length, which is the font's ascent, descent, and line gap
/// (as `Typesetting` gives it). Fonts scale linearly, so a font is measured
/// once at a reference size and its metrics kept as multiples of the size.
final class FontMetricsTable: Sendable {
  private let measurer: any TextMeasuring
  private let measured = Mutex<[FontRequest: FontMetrics]>([:])

  /// The size fonts are measured at.
  private static let referenceSize = 100.0

  init(measurer: any TextMeasuring) {
    self.measurer = measurer
  }

  /// The metrics of the style's first available font; the fallbacks when
  /// the text system has no font for it.
  func metrics(of style: ComputedStyle) -> FontMetrics {
    let request = Self.request(for: style)
    if let known = measured.withLock({ $0[request] }) { return known }
    let metrics = measure(request)
    measured.withLock { $0[request] = metrics }
    return metrics
  }

  private func measure(_ request: FontRequest) -> FontMetrics {
    guard let font = measurer.metrics(of: request) else { return .fallback }
    let size = Self.referenceSize
    return FontMetrics(
      xHeight: font.xHeight / size,
      capHeight: font.capHeight / size,
      zeroAdvance: advance(of: "0", in: request) / size,
      ideographAdvance: advance(of: "\u{6C34}", in: request) / size,
      normalLineHeight: (font.ascent + font.descent + font.lineGap) / size
    )
  }

  private func advance(of text: String, in request: FontRequest) -> Double {
    measurer.maxContentWidth(of: Paragraph(text: text, font: request))
  }

  /// The computed font properties as `Typesetting` asks for a font, at the
  /// reference size.
  static func request(for style: ComputedStyle) -> FontRequest {
    let fontStyle: Typesetting.FontStyle
    switch style.fontStyle {
    case .italic: fontStyle = .italic
    case .normal: fontStyle = .normal
    case .oblique: fontStyle = .oblique
    }
    return FontRequest(
      families: style.fontFamily.compactMap(family),
      weight: style.fontWeight,
      style: fontStyle,
      stretch: style.fontStretch,
      size: referenceSize
    )
  }

  private static func family(_ family: StyleOutput.FontFamily) -> Typesetting.FontFamily? {
    switch family {
    case .named(let name): .named(name)
    case .generic(let generic):
      Typesetting.GenericFontFamily(rawValue: generic.rawValue).map(
        Typesetting.FontFamily.generic)
    }
  }
}

import DisplayList
import StyleOutput
import Typesetting

/// Shapes text with the system's fonts, through Typesetting's
/// `FontResolver` and `TextShaper`: the same fonts Layout's `TextMeasurer`
/// measured with, so glyphs fill the widths Layout gave them.
public struct SystemGlyphRunShaper: GlyphRunShaping {
  private let resolver = FontResolver()
  private let shaper = TextShaper()

  /// Creates a shaper. It holds nothing; Typesetting remembers fonts.
  public init() {}

  public func glyphRuns(
    of text: String, style: ComputedStyle, color: Color, at placement: TextPlacement
  ) -> [GlyphRun] {
    guard let font = resolver.resolve(FontRequest(style)) else { return [] }
    let origin = placement.origin
    var penX = origin.x
    var runs: [GlyphRun] = []
    // `TextShaper` gives the runs in drawing order, left to right, in
    // either direction.
    let keepsLigatures = style.letterSpacing == 0 && placement.visibleCharacters == nil
    let features = keepsLigatures ? [] : FontFeature.optionalLigaturesOff
    for shaped in shaper.shape(text, font: font, direction: placement.direction, features: features)
    {
      var run =
        placement.caretPositions.map { shaped.placed(at: $0, start: penX - origin.x) } ?? shaped
      if let visible = placement.visibleCharacters {
        run.glyphs.removeAll { !visible.contains($0.cluster) }
      }
      runs.append(run.glyphRun(origin: Point(x: penX, y: origin.y), color: color))
      penX += shaped.advance
    }
    return runs
  }

  /// The first available font's metrics, read with CoreText; the Ahem
  /// stand-in when no font resolves.
  public func fontMetrics(of style: ComputedStyle) -> FontMetrics {
    guard let font = resolver.resolve(FontRequest(style)),
      let metrics = resolver.metrics(of: font.font)
    else { return AhemMetrics().fontMetrics(of: style) }
    return metrics
  }
}

/// A shaper used only for its default metrics.
private struct AhemMetrics: GlyphRunShaping {
  func glyphRuns(
    of text: String, style: ComputedStyle, color: Color, at placement: TextPlacement
  ) -> [GlyphRun] {
    []
  }
}

extension FontRequest {
  /// The font a computed style asks for. The two packages spell the same
  /// CSS values: `font-family`, `font-weight`, `font-style`,
  /// `font-stretch`, `font-size`. Layout makes the same request when it
  /// measures.
  init(_ style: ComputedStyle) {
    self.init(
      families: style.fontFamily.map(Self.family),
      weight: style.fontWeight,
      style: Self.fontStyle(style.fontStyle),
      stretch: style.fontStretch,
      size: style.fontSize
    )
  }

  private static func family(_ family: StyleOutput.FontFamily) -> Typesetting.FontFamily {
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

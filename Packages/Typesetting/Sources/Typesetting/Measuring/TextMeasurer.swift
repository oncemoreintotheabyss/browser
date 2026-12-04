/// Measures text with the system's fonts: ``FontResolver`` chooses them and
/// ``TextShaper`` shapes with CoreText.
public struct TextMeasurer: TextMeasuring {
  private let fontResolver = FontResolver()
  private let shaper = TextShaper()

  /// Creates a measurer. It holds nothing; fonts are remembered
  /// process-wide.
  public init() {}

  public func lines(of paragraph: Paragraph, availableWidth: Double) -> [TextLine] {
    ParagraphTypesetter(fontResolver: fontResolver, shaper: shaper)
      .lines(of: paragraph, availableWidth: availableWidth)
  }

  public func metrics(of font: FontRequest) -> FontMetrics? {
    fontResolver.resolve(font).flatMap { shaper.metrics(of: $0) }
  }
}

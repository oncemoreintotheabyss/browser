/// Measures text with the system's fonts: ``FontResolver`` chooses them and
/// ``TextShaper`` shapes with CoreText.
public struct TextMeasurer: TextMeasuring {
  private let fontResolver = FontResolver()
  private let shaper = TextShaper()

  /// What the measurer has worked out about each paragraph that does not
  /// depend on the width, shared by its copies.
  private let analyses = ParagraphAnalysisCache()

  /// Creates a measurer. It remembers the paragraphs it measures (see
  /// `ParagraphAnalysisCache`); fonts are remembered process-wide.
  public init() {}

  public func lines(of paragraph: Paragraph, availableWidth: Double) -> [TextLine] {
    let typesetter = ParagraphTypesetter(fontResolver: fontResolver, shaper: shaper)
    guard let analysis = analyses.analysis(of: paragraph, making: typesetter.analysis(of:)) else {
      return []
    }
    return typesetter.lines(of: analysis, availableWidth: availableWidth)
  }

  public func metrics(of font: FontRequest) -> FontMetrics? {
    fontResolver.resolve(font).flatMap { shaper.metrics(of: $0) }
  }
}

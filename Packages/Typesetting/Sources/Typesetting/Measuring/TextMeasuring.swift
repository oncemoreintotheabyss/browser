/// What layout asks of text: how a paragraph falls into lines for a width,
/// and what a font measures.
///
/// ``TextMeasurer`` answers with the system's fonts and CoreText.
/// ``FixedWidthTextMeasurer`` answers with arithmetic, the same on every
/// machine, for tests that must not depend on installed fonts.
public protocol TextMeasuring: Sendable {
  /// The paragraph broken into lines that fit an available width, top to
  /// bottom. A line is wider than the width only when something on it
  /// cannot be broken. The lines' ranges tile the paragraph's text. Empty
  /// for a paragraph with no text.
  ///
  /// - Parameters:
  ///   - paragraph: The text, its fonts, and how it may break.
  ///   - availableWidth: The width in CSS pixels. `.infinity` breaks only
  ///     at forced breaks.
  func lines(of paragraph: Paragraph, availableWidth: Double) -> [TextLine]

  /// The metrics of a request's first available font, or nil when no font
  /// can be found for it.
  func metrics(of font: FontRequest) -> FontMetrics?
}

/// The text of one block, ready to be broken into lines: what CSS calls
/// the contents of an inline formatting context, as far as they are text.
///
/// The paragraph's text is its spans' texts joined in order. Every offset
/// reported for a paragraph (``TextLine/range``, ``ShapedRun/range``,
/// ``ShapedGlyph/cluster``) is a UTF-16 offset into that joined text.
public struct Paragraph: Sendable, Hashable {
  /// The text and its fonts, in order.
  public var spans: [TextSpan]

  /// How the paragraph breaks into lines.
  public var style: ParagraphStyle

  /// Creates a paragraph from spans.
  public init(spans: [TextSpan], style: ParagraphStyle = ParagraphStyle()) {
    self.spans = spans
    self.style = style
  }

  /// Creates a paragraph of text in one font.
  public init(text: String, font: FontRequest, style: ParagraphStyle = ParagraphStyle()) {
    self.init(spans: [TextSpan(text: text, font: font)], style: style)
  }

  /// The spans' texts joined in order, with U+FFFC OBJECT REPLACEMENT
  /// CHARACTER for each atomic inline.
  public var text: String {
    spans.map(\.paragraphText).joined()
  }
}

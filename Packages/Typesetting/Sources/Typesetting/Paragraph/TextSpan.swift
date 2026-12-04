/// A piece of a paragraph's text in one font: the text of one inline box,
/// or of the part of one between two others.
public struct TextSpan: Sendable, Hashable {
  /// The text.
  public var text: String

  /// The font the text asks for.
  public var font: FontRequest

  /// Creates a span.
  public init(text: String, font: FontRequest) {
    self.text = text
    self.font = font
  }
}

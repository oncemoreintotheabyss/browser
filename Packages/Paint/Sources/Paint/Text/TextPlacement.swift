import DisplayList
import Typesetting

/// Where a piece of text goes, and which way it reads.
public struct TextPlacement: Sendable {
  /// Where its first run starts, on the baseline: its left edge, in either
  /// direction.
  public var origin: Point

  public var direction: TextDirection

  /// A text fragment's `TextFragment.caretPositions`, given when something
  /// other than the font spaces the text: every glyph then goes by them.
  public var caretPositions: [Double]?

  /// The characters to draw, as UTF-16 offsets into the text, or nil for all
  /// of them. The others still shape the text, so that a letter joined to one
  /// keeps its form, but are left out, and no two characters share a glyph that
  /// the font lets stand apart.
  public var visibleCharacters: Range<Int>?

  public init(
    origin: Point, direction: TextDirection = .leftToRight, caretPositions: [Double]? = nil,
    visibleCharacters: Range<Int>? = nil
  ) {
    self.origin = origin
    self.direction = direction
    self.caretPositions = caretPositions
    self.visibleCharacters = visibleCharacters
  }
}

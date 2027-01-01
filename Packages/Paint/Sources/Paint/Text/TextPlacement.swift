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

  public init(
    origin: Point, direction: TextDirection = .leftToRight, caretPositions: [Double]? = nil
  ) {
    self.origin = origin
    self.direction = direction
    self.caretPositions = caretPositions
  }
}

import DisplayList
import StyleOutput

/// A run of text on one line, from one text node.
///
/// Paint shapes `text` in the font of the text node's computed style
/// (`styledTree.style(of: node)`) and draws it with its origin at
/// (`rectangle.origin.x`, `rectangle.origin.y + baseline`).
public struct TextFragment: Sendable, Hashable, Codable {
  /// The styled tree's text node the text came from.
  public var node: StyledNodeID

  /// The text's advance width, by the height of its font's ascent plus
  /// descent, relative to the top-left corner of the parent fragment.
  public var rectangle: Rectangle

  /// The distance from the top of `rectangle` down to the baseline.
  public var baseline: Double

  /// The text as it is drawn: after white space processing, without the
  /// spaces removed at the start and end of the line
  /// ([CSS Text 3, section 4.1](https://drafts.csswg.org/css-text-3/#white-space-rules)).
  /// A preserved tab is a fragment of its own whose width reaches the next
  /// tab stop.
  public var text: String

  /// The embedding level the bidirectional algorithm gave the text: odd
  /// for right to left, even for left to right
  /// ([UAX #9](https://www.unicode.org/reports/tr9/)).
  public var bidiLevel: UInt8

  /// For each UTF-16 offset into `text`, its end included, the UTF-16
  /// offset into the text node's text (`styledTree.text(of: node)`) it
  /// stands for. They differ where white space collapsed: a space that
  /// stands for several comes from the first, and the offset after it is
  /// the next kept character's.
  public var sourceOffsets: [Int]

  /// For each UTF-16 offset into `text`, its end included, how far right of
  /// `rectangle`'s left edge the caret before that code unit goes. In
  /// right-to-left text they go down: the start is at the right.
  public var caretPositions: [Double]

  /// How much room `text-align: justify` added at each place on the line that
  /// takes any: a space, or a gap between characters in text without them.
  /// `caretPositions` counts it already. Nil on a line that is not justified.
  public var spaceJustification: Double?

  /// Creates a text fragment. With no source offsets or caret positions
  /// given, `text` stands for the text node's text from its start, and its
  /// code units are equally wide, left to right.
  public init(
    node: StyledNodeID,
    rectangle: Rectangle,
    baseline: Double,
    text: String,
    bidiLevel: UInt8 = 0,
    sourceOffsets: [Int]? = nil,
    caretPositions: [Double]? = nil,
    spaceJustification: Double? = nil
  ) {
    let length = text.utf16.count
    self.node = node
    self.rectangle = rectangle
    self.baseline = baseline
    self.text = text
    self.bidiLevel = bidiLevel
    self.spaceJustification = spaceJustification
    self.sourceOffsets = sourceOffsets ?? Array(0...length)
    self.caretPositions =
      caretPositions
      ?? (0...length).map { length == 0 ? 0 : rectangle.size.width * Double($0) / Double(length) }
  }
}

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

  /// Creates a text fragment.
  public init(node: StyledNodeID, rectangle: Rectangle, baseline: Double, text: String) {
    self.node = node
    self.rectangle = rectangle
    self.baseline = baseline
    self.text = text
  }
}

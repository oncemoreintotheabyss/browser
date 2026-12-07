import DisplayList
import Layout
import StyleOutput

/// Selected text to highlight: for each text node with selected text, which
/// of its UTF-16 code units (offsets into `styledTree.text(of:)`), and the
/// color to paint behind them.
public struct TextSelectionHighlight: Sendable, Hashable {
  public var ranges: [StyledNodeID: Range<Int>]
  public var color: Color

  public init(ranges: [StyledNodeID: Range<Int>], color: Color) {
    self.ranges = ranges
    self.color = color
  }

  /// The rectangle to fill behind the selected part of `text`, or nil when
  /// none of it is selected: as wide as the selected characters and as
  /// tall as the line box the text is on, so the highlights of a selection
  /// that crosses lines meet. `origin` is the absolute top-left corner of
  /// the text's parent fragment, and `line` the line box, absolute.
  func rectangle(for text: TextFragment, parentOrigin origin: Point, line: Rectangle?) -> Rectangle?
  {
    guard let selected = ranges[text.node], !selected.isEmpty,
      let extent = text.horizontalExtent(ofSource: selected),
      extent.upperBound > extent.lowerBound
    else { return nil }
    let top = line?.origin.y ?? origin.y + text.rectangle.origin.y
    let height = line?.size.height ?? text.rectangle.size.height
    return Rectangle(
      left: origin.x + text.rectangle.origin.x + extent.lowerBound,
      top: top,
      width: extent.upperBound - extent.lowerBound,
      height: height
    )
  }
}

import DisplayList
import Layout
import StyleOutput

extension LayerPainter {
  /// The collapsed borders of the table `placed`, which go over the
  /// backgrounds of its cells
  /// ([CSS 2, section 17.6.2](https://drafts.csswg.org/css2/#collapsing-borders)).
  mutating func paintCollapsedBorders(of placed: PlacedBox) {
    guard let pieces = placed.box.collapsedBorders, let node = placed.box.node,
      styledTree.style(of: node).visibility == .visible
    else { return }
    let borders = pieces.compactMap { piece -> Command? in
      let rectangle = snapping.snap(
        Rectangle(
          origin: placed.origin.offset(by: piece.rectangle.origin), size: piece.rectangle.size))
      return piece.border(in: rectangle).map { .drawBorder(border: $0) }
    }
    append(borders)
  }
}

extension CollapsedBorderPiece {
  /// The piece as the top or left side of a box that is all border.
  fileprivate func border(in rectangle: Rectangle) -> Border? {
    let isHorizontal = axis == .horizontal
    let width = isHorizontal ? rectangle.size.height : rectangle.size.width
    guard width > 0, color.alpha > 0, let style = collapsedStyle else { return nil }
    let edge = BorderEdge(width: width, color: Color(color), style: style)
    return Border(
      outline: RoundedRectangle(rectangle: rectangle), top: isHorizontal ? edge : .none,
      right: .none, bottom: .none, left: isHorizontal ? .none : edge)
  }

  /// In this model `inset` is the same as `ridge`, and `outset` as `groove`
  /// ([CSS Tables 3, section 5.3.4](https://drafts.csswg.org/css-tables-3/#border-style-overrides)).
  private var collapsedStyle: BorderStyle? {
    switch style {
    case .inset: .ridge
    case .outset: .groove
    default: BoxDecorations.borderStyle(for: style)
    }
  }
}

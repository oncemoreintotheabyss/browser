import DisplayList
import Layout
import StyleOutput

/// The glyphs a `background-clip: text` layer is painted within.
///
/// [CSS Backgrounds 4, background-clip](https://drafts.csswg.org/css-backgrounds-4/#valdef-background-clip-text):
/// "The background is painted within (clipped to) the intersection of the
/// border box and the geometry of the text in the element and its in-flow
/// and floated descendants." Absolutely and fixed positioned descendants
/// are out of flow, so their text is left out; their own descendants with
/// them. Text decorations and shadows are not part of the text's geometry
/// here.
struct BackgroundText {
  let styledTree: StyledTree
  let textShaper: any GlyphRunShaping
  let snapping: PixelSnapping

  /// The glyph runs of the text in `placed` and its in-flow and floated
  /// descendants, in tree order.
  func glyphRuns(in placed: PlacedBox) -> [GlyphRun] {
    glyphRuns(inChildrenOf: placed.box, origin: placed.origin)
  }

  private func glyphRuns(inChildrenOf box: BoxFragment, origin: Point) -> [GlyphRun] {
    box.shownChildren.flatMap { glyphRuns(in: $0, parentOrigin: origin) }
  }

  private func glyphRuns(in fragment: Fragment, parentOrigin: Point) -> [GlyphRun] {
    switch fragment {
    case .text(let text):
      return TextFragmentShaper(styledTree: styledTree, textShaper: textShaper, snapping: snapping)
        .glyphRuns(of: text, parentOrigin: parentOrigin)
    case .line(let line):
      let origin = parentOrigin.offset(by: line.rectangle.origin)
      return line.children.flatMap { glyphRuns(in: $0, parentOrigin: origin) }
    case .box(let box):
      guard !isOutOfFlow(box) else { return [] }
      let placed = PlacedBox(box: box, parentOrigin: parentOrigin)
      return glyphRuns(in: placed)
    }
  }

  /// Whether a box is absolutely positioned (`absolute` or `fixed`).
  private func isOutOfFlow(_ box: BoxFragment) -> Bool {
    guard let node = box.node else { return false }
    let position = styledTree.style(of: node).position
    return position == .absolute || position == .fixed
  }
}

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
  /// descendants, in tree order: what shows of it, ellipses included.
  func glyphRuns(in placed: PlacedBox) -> [GlyphRun] {
    glyphRuns(inChildrenOf: placed.box, origin: placed.origin)
  }

  private func glyphRuns(inChildrenOf box: BoxFragment, origin: Point) -> [GlyphRun] {
    box.shownChildren.flatMap { glyphRuns(in: $0, parentOrigin: origin) }
  }

  private func glyphRuns(
    in fragment: Fragment, parentOrigin: Point, visiblePart: VisiblePart? = nil
  ) -> [GlyphRun] {
    switch fragment {
    case .text(let text):
      return TextFragmentShaper(styledTree: styledTree, textShaper: textShaper, snapping: snapping)
        .glyphRuns(of: text, parentOrigin: parentOrigin, visiblePart: visiblePart)
    case .line(let line):
      let origin = parentOrigin.offset(by: line.rectangle.origin)
      let visiblePart = VisiblePart(of: line, at: origin)
      let items = line.children + (line.ellipsis.map { [.text($0)] } ?? [])
      let marks = (line.truncation?.marks ?? []).map(Fragment.text)
      return items.flatMap { glyphRuns(in: $0, parentOrigin: origin, visiblePart: visiblePart) }
        + marks.flatMap { glyphRuns(in: $0, parentOrigin: origin) }
    case .box(let box):
      guard !isOutOfFlow(box) else { return [] }
      let placed = PlacedBox(box: box, parentOrigin: parentOrigin)
      if box.kind == .inline {
        return box.shownChildren.flatMap {
          glyphRuns(in: $0, parentOrigin: placed.origin, visiblePart: visiblePart)
        }
      }
      let left = placed.borderBox.origin.x
      let right = left + placed.borderBox.size.width
      if let visiblePart, visiblePart.hidesAll(from: left, to: right) { return [] }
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

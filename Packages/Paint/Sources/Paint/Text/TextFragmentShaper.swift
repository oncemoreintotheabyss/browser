import DisplayList
import Layout
import StyleOutput

/// Shapes a text fragment where it is on the page: in its parent element's
/// font and `-webkit-text-fill-color` (Compat), which is `color` unless set,
/// with its origin `baseline` below the top of its rectangle. Shadows and
/// decorations take their own colors, not this one.
///
/// The baseline is snapped to a device pixel, the horizontal position is
/// not (Raster keeps glyphs at fractional positions, so they stay where
/// Layout measured them). Text that is only spaces and tabs draws no ink and
/// has no runs: Layout gives a preserved tab a fragment of its own whose
/// `text` is a tab, and says it draws nothing.
struct TextFragmentShaper {
  let styledTree: StyledTree
  let textShaper: any GlyphRunShaping
  let snapping: PixelSnapping

  /// Where the fragment's first run starts: its left edge, on its snapped
  /// baseline.
  func origin(of text: TextFragment, parentOrigin: Point) -> Point {
    Point(
      x: parentOrigin.x + text.rectangle.origin.x,
      y: snapping.snap(parentOrigin.y + text.rectangle.origin.y + text.baseline)
    )
  }

  /// The fragment's glyph runs, none of them empty.
  func glyphRuns(of text: TextFragment, parentOrigin: Point) -> [GlyphRun] {
    guard text.text.contains(where: { $0 != " " && $0 != "\t" }) else { return [] }
    let style = styledTree.style(of: text.node)
    // A right-to-left fragment's text is in logical order (Layout's
    // contract): shaping it right to left puts its glyphs in visual order.
    return textShaper.glyphRuns(
      of: text.text,
      style: style,
      origin: origin(of: text, parentOrigin: parentOrigin),
      color: Color(style.webkitTextFillColor.resolved(currentColor: style.color)),
      direction: text.isRightToLeft ? .rightToLeft : .leftToRight
    ).filter { !$0.glyphs.isEmpty }
  }
}

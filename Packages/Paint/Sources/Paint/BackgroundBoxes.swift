import DisplayList
import Layout
import StyleOutput

/// A box's border, padding, and content boxes in absolute coordinates,
/// snapped: what `background-origin` and `background-clip` name.
struct BackgroundBoxes {
  let borderBox: Rectangle
  let paddingBox: Rectangle
  let contentBox: Rectangle

  /// The glyph runs of the box's text, for `background-clip: text`
  /// (``BackgroundText``); empty when no layer clips to text.
  let text: [GlyphRun]

  init(placed: PlacedBox, snapping: PixelSnapping, text: [GlyphRun] = []) {
    borderBox = snapping.snap(placed.borderBox)
    paddingBox = snapping.snap(placed.paddingBox)
    let content = placed.box.contentBox
    contentBox = snapping.snap(
      Rectangle(origin: placed.parentOrigin.offset(by: content.origin), size: content.size))
    self.text = text
  }

  /// Where a layer with this `background-clip` is painted: the box it
  /// names; for `border-area`, each side of the border box outside the
  /// padding box (top, right, bottom, left) that has a width; for `text`,
  /// the glyphs of the box's text inside its border box; for
  /// `border-area text`, both. Empty when there is nothing to paint in.
  ///
  /// [CSS Backgrounds 4, background-clip](https://drafts.csswg.org/css-backgrounds-4/#valdef-background-clip-border-area):
  /// `border-area` is "the area painted by the border, taking border-width
  /// and border-style into account but ignoring any transparency introduced
  /// by the border-color". A side whose style is `none` or `hidden` has a
  /// used width of 0, so the fragment's border widths account for both.
  func regions(of clip: BackgroundClip) -> [BackgroundClipRegion] {
    switch clip {
    case .borderArea: borderArea
    case .borderAreaText: borderArea + glyphs
    case .borderBox: [.rectangle(borderBox)]
    case .contentBox: [.rectangle(contentBox)]
    case .paddingBox: [.rectangle(paddingBox)]
    case .text: glyphs
    }
  }

  func rectangle(of box: BackgroundBox) -> Rectangle {
    switch box {
    case .borderBox: borderBox
    case .contentBox: contentBox
    case .paddingBox: paddingBox
    }
  }

  private var borderArea: [BackgroundClipRegion] {
    let top = Rectangle(
      left: borderBox.origin.x,
      top: borderBox.origin.y,
      width: borderBox.size.width,
      height: paddingBox.origin.y - borderBox.origin.y
    )
    let right = Rectangle(
      left: paddingBox.maxX,
      top: paddingBox.origin.y,
      width: borderBox.maxX - paddingBox.maxX,
      height: paddingBox.size.height
    )
    let bottom = Rectangle(
      left: borderBox.origin.x,
      top: paddingBox.maxY,
      width: borderBox.size.width,
      height: borderBox.maxY - paddingBox.maxY
    )
    let left = Rectangle(
      left: borderBox.origin.x,
      top: paddingBox.origin.y,
      width: paddingBox.origin.x - borderBox.origin.x,
      height: paddingBox.size.height
    )
    return [top, right, bottom, left]
      .filter { $0.size.width > 0 && $0.size.height > 0 }
      .map { .rectangle($0) }
  }

  private var glyphs: [BackgroundClipRegion] {
    text.isEmpty ? [] : [.glyphs(bounds: borderBox, glyphRuns: text)]
  }
}

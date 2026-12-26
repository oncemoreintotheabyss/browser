import DisplayList
import Layout
import StyleOutput

/// A box's border, padding, and content boxes in absolute coordinates,
/// snapped: what `background-origin` and `background-clip` name.
struct BackgroundBoxes {
  let borderBox: Rectangle
  let paddingBox: Rectangle
  let contentBox: Rectangle

  init(placed: PlacedBox, snapping: PixelSnapping) {
    borderBox = snapping.snap(placed.borderBox)
    paddingBox = snapping.snap(placed.paddingBox)
    let content = placed.box.contentBox
    contentBox = snapping.snap(
      Rectangle(origin: placed.parentOrigin.offset(by: content.origin), size: content.size))
  }

  /// The box a `background-clip` names; nil for `border-area` and `text`, which are not drawn
  /// yet (#3329), so a layer clipped to them paints nothing.
  func rectangle(of clip: BackgroundClip) -> Rectangle? {
    clip.box.map(rectangle(of:))
  }

  func rectangle(of box: BackgroundBox) -> Rectangle {
    switch box {
    case .borderBox: borderBox
    case .contentBox: contentBox
    case .paddingBox: paddingBox
    }
  }
}

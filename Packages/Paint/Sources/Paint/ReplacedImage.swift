import DisplayList
import Layout
import StyleOutput

/// The commands that draw a replaced element's image: the whole image,
/// scaled into the content box, and clipped to its curve when the box has
/// rounded corners.
///
/// [CSS 2, appendix E.2](https://drafts.csswg.org/css2/#painting-order)
/// paints "the replaced content, atomically" after the element's own
/// background and border, in step 7 for a block-level replaced element and
/// as part of the line for an inline one. `object-fit` is not in the
/// computed style yet, so the image fills the content box, as its initial
/// value `fill` says
/// ([CSS Images 3, section 5.5](https://drafts.csswg.org/css-images-3/#the-object-fit)).
struct ReplacedImage {
  let placed: PlacedBox
  let content: ReplacedContent
  let style: ComputedStyle
  let snapping: PixelSnapping

  /// `drawImage`, in a clip where the corners are rounded, or nothing when
  /// there is nothing to draw: no image (not loaded, or broken), no size, an
  /// empty content box, or a box that is not visible.
  var commands: [Command] {
    guard style.visibility == .visible, let image = content.image,
      let width = content.pixelWidth ?? content.naturalWidth,
      let height = content.pixelHeight ?? content.naturalHeight,
      width > 0, height > 0
    else { return [] }
    let contentBox = placed.box.contentBox
    let destination = snapping.snap(
      Rectangle(origin: placed.parentOrigin.offset(by: contentBox.origin), size: contentBox.size))
    guard destination.size.width > 0, destination.size.height > 0 else { return [] }
    let draw = Command.drawImage(
      image: ImageIdentifier(rawValue: image),
      source: Rectangle(left: 0, top: 0, width: width, height: height),
      destination: destination
    )
    let edge = contentEdge(around: destination)
    return edge.isSquare ? [draw] : [.pushRoundedClip(roundedRectangle: edge), draw, .popClip]
  }

  /// The content box with its corners: "replaced element content" clips "to
  /// the curved content edge" (CSS Backgrounds 3, section 4.3), whose radii
  /// are the padding edge's less the padding (section 4.2).
  private func contentEdge(around contentBox: Rectangle) -> RoundedRectangle {
    CornerRadii(style: style, borderBox: snapping.snap(placed.borderBox))
      .inset(by: placed.box.border).inset(by: placed.box.padding).rounding(contentBox)
  }
}

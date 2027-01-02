import DisplayList
import Layout
import StyleOutput

/// The commands that draw a replaced element's image: sized by `object-fit`,
/// placed in the content box by `object-position`, and clipped to that box when
/// it reaches outside it or the box has rounded corners.
///
/// [CSS 2, appendix E.2](https://drafts.csswg.org/css2/#painting-order)
/// paints "the replaced content, atomically" after the element's own
/// background and border, in step 7 for a block-level replaced element and
/// as part of the line for an inline one.
struct ReplacedImage {
  let placed: PlacedBox
  let content: ReplacedContent
  let style: ComputedStyle
  let snapping: PixelSnapping

  /// `drawImage`, in a clip where one is needed, or nothing when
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
    let object = object(in: destination)
    let draw = Command.drawImage(
      image: ImageIdentifier(rawValue: image),
      source: Rectangle(left: 0, top: 0, width: width, height: height),
      destination: object
    )
    let edge = contentEdge(around: destination)
    if !edge.isSquare { return [.pushRoundedClip(roundedRectangle: edge), draw, .popClip] }
    return destination.contains(object)
      ? [draw] : [.pushClip(rectangle: destination), draw, .popClip]
  }

  /// Where the whole image goes, its content box being `box`. The position is
  /// "resolved using the concrete object size as the object area and the content
  /// box as the positioning area", so a percentage is of the space left over
  /// ([CSS Images 3, section 4.6](https://drafts.csswg.org/css-images-3/#the-object-position)).
  private func object(in box: Rectangle) -> Rectangle {
    guard content.hasNaturalAspectRatio, let width = content.naturalWidth,
      let height = content.naturalHeight, width > 0, height > 0
    else { return box }
    let natural = Size(width: width, height: height)
    let size = ObjectSize(fit: style.objectFit, natural: natural).size(in: box.size)
    let position = style.objectPosition
    return snapping.snap(
      Rectangle(
        left: box.origin.x + position.horizontal.resolved(against: box.size.width - size.width),
        top: box.origin.y + position.vertical.resolved(against: box.size.height - size.height),
        width: size.width, height: size.height))
  }

  /// The content box with its corners: "replaced element content" clips "to
  /// the curved content edge" (CSS Backgrounds 3, section 4.3), whose radii
  /// are the padding edge's less the padding (section 4.2).
  private func contentEdge(around contentBox: Rectangle) -> RoundedRectangle {
    CornerRadii(style: style, borderBox: snapping.snap(placed.borderBox))
      .inset(by: placed.box.border).inset(by: placed.box.padding).rounding(contentBox)
  }
}

extension Rectangle {
  /// Whether no part of `other` is outside this rectangle.
  fileprivate func contains(_ other: Rectangle) -> Bool {
    other.origin.x >= origin.x && other.origin.y >= origin.y
      && other.origin.x + other.size.width <= origin.x + size.width
      && other.origin.y + other.size.height <= origin.y + size.height
  }
}

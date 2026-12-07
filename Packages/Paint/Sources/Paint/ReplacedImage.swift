import DisplayList
import Layout
import StyleOutput

/// The command that draws a replaced element's image: the whole image,
/// scaled into the content box.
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

  /// The `drawImage` command, or nil when there is nothing to draw: no
  /// image (not loaded, or broken), no size, an empty content box, or a
  /// box that is not visible.
  var command: Command? {
    guard style.visibility == .visible, let image = content.image,
      let width = content.pixelWidth ?? content.naturalWidth,
      let height = content.pixelHeight ?? content.naturalHeight,
      width > 0, height > 0
    else { return nil }
    let contentBox = placed.box.contentBox
    let destination = snapping.snap(
      Rectangle(origin: placed.parentOrigin.offset(by: contentBox.origin), size: contentBox.size))
    guard destination.size.width > 0, destination.size.height > 0 else { return nil }
    return .drawImage(
      image: ImageIdentifier(rawValue: image),
      source: Rectangle(left: 0, top: 0, width: width, height: height),
      destination: destination
    )
  }
}

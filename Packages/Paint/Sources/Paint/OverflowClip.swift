import DisplayList
import Layout
import StyleOutput

/// The rectangle a box clips its content to, from `overflow-x` and
/// `overflow-y`.
///
/// [CSS Overflow 3, section 3.1](https://drafts.csswg.org/css-overflow-3/#overflow-properties):
/// with `hidden`, `scroll`, or `auto` "the box's content is clipped to its
/// padding box", and with `clip` to its overflow clip edge, which is the
/// padding box while `overflow-clip-margin` is 0 (it is not in the computed
/// style yet). The properties apply to block containers, so an inline box
/// clips nothing. A value of `visible` on one axis leaves that axis
/// unclipped, which only happens next to `clip`: the rectangle then reaches
/// ``unclippedExtent`` past the padding box on that axis.
///
/// The root element's `overflow` applies to the viewport (section 3.3), and
/// the viewport is the surface, so the root clips nothing here.
enum OverflowClip {
  /// How far an axis that is not clipped reaches, in CSS pixels, both ways:
  /// far past any surface Raster can make (16384 device pixels).
  static let unclippedExtent: Double = 1_000_000

  /// The absolute clip rectangle of a box, or nil when it clips nothing.
  static func rectangle(
    for placed: PlacedBox,
    style: ComputedStyle,
    isRoot: Bool,
    snapping: PixelSnapping
  ) -> Rectangle? {
    guard !isRoot, placed.box.kind != .inline else { return nil }
    let clipsX = style.overflowX != .visible
    let clipsY = style.overflowY != .visible
    guard clipsX || clipsY else { return nil }

    var clip = snapping.snap(placed.paddingBox)
    if !clipsX {
      clip.origin.x -= unclippedExtent
      clip.size.width += 2 * unclippedExtent
    }
    if !clipsY {
      clip.origin.y -= unclippedExtent
      clip.size.height += 2 * unclippedExtent
    }
    return clip
  }
}

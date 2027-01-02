import DisplayList
import Layout
import StyleOutput

/// The rectangle a box clips its content to, from `overflow-x` and
/// `overflow-y`.
///
/// [CSS Overflow 3, section 3.1](https://drafts.csswg.org/css-overflow-3/#overflow-properties):
/// the box's content is clipped to its overflow clip edge, which is its padding
/// edge unless `overflow-clip-margin` moves it (``OverflowClipEdge``). The
/// properties apply to block containers, so an inline box clips nothing. A
/// value of `visible` on one axis leaves that axis unclipped, which only
/// happens next to `clip`: the rectangle then reaches ``unclippedExtent`` past
/// the edge on that axis.
///
/// The root element's `overflow` applies to the viewport (section 3.3), and
/// the viewport is the surface, so the root's `overflow` clips nothing here.
/// Its used value is then `visible`, which paint containment turns into
/// `clip` ([CSS Containment 2, section 3.5](https://drafts.csswg.org/css-contain-2/#containment-paint)),
/// so a root with paint containment clips to its overflow clip edge.
enum OverflowClip {
  /// How far an axis that is not clipped reaches, in CSS pixels, both ways:
  /// far past any surface Raster can make (16384 device pixels).
  static let unclippedExtent: Double = 1_000_000

  /// The command that pushes a box's clip, or nil when it clips nothing.
  ///
  /// [CSS Backgrounds 3, section 5.3](https://drafts.csswg.org/css-backgrounds-3/#corner-clipping):
  /// "the content of the element is clipped to the appropriate curve" when
  /// `overflow` clips. "The overflow clip edge is shaped in the corners exactly
  /// the same way as an outer box-shadow with a spread radius of the same
  /// cumulative offset from the box's border edge" (CSS Overflow 4, section
  /// 3.2). A box clipped on one axis only keeps a square clip.
  static func push(
    for placed: PlacedBox,
    style: ComputedStyle,
    isRoot: Bool,
    snapping: PixelSnapping
  ) -> Command? {
    guard let clip = rectangle(for: placed, style: style, isRoot: isRoot, snapping: snapping)
    else { return nil }
    let isContained = PaintContainment.applies(to: placed.box.kind, style: style)
    guard isContained || (style.overflowX != .visible && style.overflowY != .visible) else {
      return .pushClip(rectangle: clip)
    }
    let borderBox = snapping.snap(placed.borderBox)
    let radii = CornerRadii(style: style, borderBox: borderBox)
    guard !radii.isZero, placed.box.tableGrid == nil else { return .pushClip(rectangle: clip) }
    let border = placed.box.border
    let outset = OverflowClipEdge(style: style, border: border, padding: placed.box.padding).outset
    var edge = radii.rounding(borderBox).spread(
      top: outset.top - border.top, right: outset.right - border.right,
      bottom: outset.bottom - border.bottom, left: outset.left - border.left)
    edge.rectangle = clip
    return edge.isSquare
      ? .pushClip(rectangle: clip) : .pushRoundedClip(roundedRectangle: edge)
  }

  /// The absolute clip rectangle of a box, or nil when it clips nothing.
  static func rectangle(
    for placed: PlacedBox,
    style: ComputedStyle,
    isRoot: Bool,
    snapping: PixelSnapping
  ) -> Rectangle? {
    guard placed.box.kind != .inline else { return nil }
    let isContained = PaintContainment.applies(to: placed.box.kind, style: style)
    let clipsX = isContained || (!isRoot && style.overflowX != .visible)
    let clipsY = isContained || (!isRoot && style.overflowY != .visible)
    guard clipsX || clipsY else { return nil }

    // A table's `overflow` is its wrapper box's, captions and all (CSS Tables
    // 3, section 3.6.1).
    let isWrapper = placed.box.tableGrid != nil
    let outset = OverflowClipEdge(
      style: style, border: isWrapper ? .zero : placed.box.border,
      padding: isWrapper ? .zero : placed.box.padding
    ).outset
    let edge = RoundedRectangle(rectangle: isWrapper ? placed.borderBox : placed.paddingBox)
      .spread(top: outset.top, right: outset.right, bottom: outset.bottom, left: outset.left)
    var clip = snapping.snap(edge.rectangle)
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

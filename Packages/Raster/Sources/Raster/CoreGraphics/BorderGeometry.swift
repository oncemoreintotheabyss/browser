import CoreGraphics
import DisplayList

/// The shapes a border is drawn from: the band between its outer and inner
/// edges, and the part of the box that belongs to each side.
struct BorderGeometry {
  let border: Border

  /// The outer edge: the border box.
  let outer: RoundedRectanglePath

  /// The inner edge, the padding box: the outline moved inward by each
  /// side's width, its radii shrunk by the same amounts. When the sides are
  /// so wide that they meet, it has no area.
  let inner: RoundedRectanglePath

  init(_ border: Border) {
    self.border = border
    outer = RoundedRectanglePath(border.outline)
    inner = Self.edge(of: border, outer: outer, inset: 1)
  }

  /// The outline moved inward by a share of each side's width: 0 is the
  /// outer edge, 1 the inner edge, and 0.5 the line down the middle of the
  /// band.
  func edge(inset share: Double) -> RoundedRectanglePath {
    Self.edge(of: border, outer: outer, inset: share)
  }

  private static func edge(of border: Border, outer: RoundedRectanglePath, inset share: Double)
    -> RoundedRectanglePath
  {
    let bounds = outer.bounds
    let (fullLeft, fullRight) = fitted(border.left.width, border.right.width, into: bounds.width)
    let (fullTop, fullBottom) = fitted(border.top.width, border.bottom.width, into: bounds.height)
    let (left, right) = (fullLeft * share, fullRight * share)
    let (top, bottom) = (fullTop * share, fullBottom * share)
    let hole = Rectangle(
      left: bounds.minX + left,
      top: bounds.minY + top,
      width: bounds.width - left - right,
      height: bounds.height - top - bottom
    )
    return RoundedRectanglePath(
      RoundedRectangle(
        rectangle: hole,
        topLeft: shrunk(outer.topLeft, horizontally: left, vertically: top),
        topRight: shrunk(outer.topRight, horizontally: right, vertically: top),
        bottomRight: shrunk(outer.bottomRight, horizontally: right, vertically: bottom),
        bottomLeft: shrunk(outer.bottomLeft, horizontally: left, vertically: bottom)
      )
    )
  }

  /// The ring between two insets of the outline (see ``edge(inset:)``).
  /// Fill it, or clip to it, with the even-odd rule.
  func ring(from outerShare: Double, to innerShare: Double) -> CGPath {
    let path = CGMutablePath()
    path.addPath(edge(inset: outerShare).path)
    let hole = edge(inset: innerShare)
    if !hole.bounds.isEmpty {
      path.addPath(hole.path)
    }
    return path
  }

  /// Two opposite widths, never negative, scaled down together when they
  /// add up to more than the room there is for them.
  private static func fitted(_ first: Double, _ second: Double, into room: Double) -> (
    Double, Double
  ) {
    let first = max(first, 0)
    let second = max(second, 0)
    let total = first + second
    guard total > room, total > 0 else { return (first, second) }

    return (first * room / total, second * room / total)
  }

  private static func shrunk(_ radii: CGSize, horizontally: Double, vertically: Double) -> Size {
    Size(width: max(radii.width - horizontally, 0), height: max(radii.height - vertically, 0))
  }

  /// The band between the border box and the padding box. Fill it with the
  /// even-odd rule.
  var band: CGPath {
    ring(from: 0, to: 1)
  }

  /// The part of the box a side owns: a polygon that holds all of the
  /// side's share of the band and none of another side's.
  ///
  /// Two sides are joined along the line from a corner of the border box to
  /// the matching corner of the padding box, as CSS describes. Where the
  /// padding box's own corner is rounded, the band reaches inside that
  /// corner, and there the join carries on to the far corner of the curve's
  /// bounding box.
  func region(of side: BorderSide) -> CGPath {
    let outside = outer.bounds.corners
    let inside = inner.bounds.corners
    let far = inner.cornerCurveEnds
    let points =
      switch side {
      case .bottom:
        [
          outside.bottomRight, outside.bottomLeft, inside.bottomLeft,
          far.bottomLeft, far.bottomRight, inside.bottomRight,
        ]
      case .left:
        [
          outside.bottomLeft, outside.topLeft, inside.topLeft,
          far.topLeft, far.bottomLeft, inside.bottomLeft,
        ]
      case .right:
        [
          outside.topRight, outside.bottomRight, inside.bottomRight,
          far.bottomRight, far.topRight, inside.topRight,
        ]
      case .top:
        [
          outside.topLeft, outside.topRight, inside.topRight,
          far.topRight, far.topLeft, inside.topLeft,
        ]
      }

    let path = CGMutablePath()
    path.addLines(between: points)
    path.closeSubpath()
    return path
  }
}

/// One of the four sides of a border, in CSS order.
enum BorderSide: CaseIterable {
  case top
  case right
  case bottom
  case left
}

extension RoundedRectanglePath {
  /// For each corner, the corner of its curve's bounding box that is
  /// farthest from the rectangle's own corner. For a square corner, that
  /// is the rectangle's corner itself.
  var cornerCurveEnds: RectangleCorners {
    RectangleCorners(
      topLeft: CGPoint(x: bounds.minX + topLeft.width, y: bounds.minY + topLeft.height),
      topRight: CGPoint(x: bounds.maxX - topRight.width, y: bounds.minY + topRight.height),
      bottomRight: CGPoint(x: bounds.maxX - bottomRight.width, y: bounds.maxY - bottomRight.height),
      bottomLeft: CGPoint(x: bounds.minX + bottomLeft.width, y: bounds.maxY - bottomLeft.height)
    )
  }
}

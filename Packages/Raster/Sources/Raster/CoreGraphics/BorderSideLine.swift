import CoreGraphics

/// The line a dashed or dotted side is stroked along: one side of a rounded
/// rectangle with the whole corner at each end.
///
/// It is two paths that both start at the middle of the side's straight
/// part and run outward, one to each end. A dash pattern starts afresh on
/// each, so the pattern is the same on both halves and is centered on the
/// side, with no need to measure the length of a curve.
struct BorderSideLine {
  /// The rounded rectangle the side belongs to.
  let outline: RoundedRectanglePath

  /// Which side.
  let side: BorderSide

  var path: CGPath {
    let ends = ends
    let middle = CGPoint(
      x: (ends.first.straight.x + ends.second.straight.x) / 2,
      y: (ends.first.straight.y + ends.second.straight.y) / 2
    )
    let path = CGMutablePath()
    for end in [ends.first, ends.second] {
      path.move(to: middle)
      path.addLine(to: end.straight)
      RoundedRectanglePath.addCorner(to: path, around: end.corner, end: end.curve)
    }
    return path
  }

  /// One end of a side: where its straight part stops, the corner of the
  /// rectangle beyond it, and where the corner's curve stops on the next
  /// side.
  struct End {
    let straight: CGPoint
    let corner: CGPoint
    let curve: CGPoint
  }

  /// The side's two ends, on the rounded rectangle's outline.
  private var ends: (first: End, second: End) {
    let corners = outline.bounds.corners
    let starts = outline.cornerCurveStarts
    let stops = outline.cornerCurveStops
    let topLeft = (corner: corners.topLeft, start: starts.topLeft, stop: stops.topLeft)
    let topRight = (corner: corners.topRight, start: starts.topRight, stop: stops.topRight)
    let bottomRight = (
      corner: corners.bottomRight, start: starts.bottomRight, stop: stops.bottomRight
    )
    let bottomLeft = (corner: corners.bottomLeft, start: starts.bottomLeft, stop: stops.bottomLeft)
    // Going clockwise, a side runs from where one corner's curve stops to
    // where the next corner's curve starts.
    let (before, after) =
      switch side {
      case .bottom: (bottomRight, bottomLeft)
      case .left: (bottomLeft, topLeft)
      case .right: (topRight, bottomRight)
      case .top: (topLeft, topRight)
      }
    return (
      first: End(straight: before.stop, corner: before.corner, curve: before.start),
      second: End(straight: after.start, corner: after.corner, curve: after.stop)
    )
  }
}

extension RoundedRectanglePath {
  /// Going clockwise around the outline, the point where each corner's
  /// curve starts.
  var cornerCurveStarts: RectangleCorners {
    RectangleCorners(
      topLeft: CGPoint(x: bounds.minX, y: bounds.minY + topLeft.height),
      topRight: CGPoint(x: bounds.maxX - topRight.width, y: bounds.minY),
      bottomRight: CGPoint(x: bounds.maxX, y: bounds.maxY - bottomRight.height),
      bottomLeft: CGPoint(x: bounds.minX + bottomLeft.width, y: bounds.maxY)
    )
  }

  /// Going clockwise around the outline, the point where each corner's
  /// curve stops.
  var cornerCurveStops: RectangleCorners {
    RectangleCorners(
      topLeft: CGPoint(x: bounds.minX + topLeft.width, y: bounds.minY),
      topRight: CGPoint(x: bounds.maxX, y: bounds.minY + topRight.height),
      bottomRight: CGPoint(x: bounds.maxX - bottomRight.width, y: bounds.maxY),
      bottomLeft: CGPoint(x: bounds.minX, y: bounds.maxY - bottomLeft.height)
    )
  }
}

import CoreGraphics
import DisplayList

/// Builds the outline of a rounded rectangle whose corners are quarter
/// ellipses.
struct RoundedRectanglePath {
  /// How far along a corner's tangent a cubic Bézier's control point sits
  /// to approximate a quarter ellipse: 4/3 * (sqrt(2) - 1).
  static let controlPointDistance = 0.552_284_749_830_793_4

  let bounds: CGRect
  let topLeft: CGSize
  let topRight: CGSize
  let bottomRight: CGSize
  let bottomLeft: CGSize

  init(_ roundedRectangle: RoundedRectangle) {
    bounds = CGRect(roundedRectangle.rectangle).standardized
    topLeft = Self.clamped(roundedRectangle.topLeft, to: bounds)
    topRight = Self.clamped(roundedRectangle.topRight, to: bounds)
    bottomRight = Self.clamped(roundedRectangle.bottomRight, to: bounds)
    bottomLeft = Self.clamped(roundedRectangle.bottomLeft, to: bounds)
  }

  /// A corner's radii, kept between zero and the size of the rectangle.
  private static func clamped(_ radii: Size, to bounds: CGRect) -> CGSize {
    CGSize(
      width: min(max(radii.width, 0), bounds.width),
      height: min(max(radii.height, 0), bounds.height)
    )
  }

  /// The closed outline, clockwise on screen from the end of the top-left
  /// corner.
  var path: CGPath {
    let path = CGMutablePath()
    let corners = bounds.corners
    path.move(to: CGPoint(x: bounds.minX + topLeft.width, y: bounds.minY))
    path.addLine(to: CGPoint(x: bounds.maxX - topRight.width, y: bounds.minY))
    Self.addCorner(
      to: path, around: corners.topRight,
      end: CGPoint(x: bounds.maxX, y: bounds.minY + topRight.height))
    path.addLine(to: CGPoint(x: bounds.maxX, y: bounds.maxY - bottomRight.height))
    Self.addCorner(
      to: path,
      around: corners.bottomRight,
      end: CGPoint(x: bounds.maxX - bottomRight.width, y: bounds.maxY)
    )
    path.addLine(to: CGPoint(x: bounds.minX + bottomLeft.width, y: bounds.maxY))
    Self.addCorner(
      to: path,
      around: corners.bottomLeft,
      end: CGPoint(x: bounds.minX, y: bounds.maxY - bottomLeft.height)
    )
    path.addLine(to: CGPoint(x: bounds.minX, y: bounds.minY + topLeft.height))
    Self.addCorner(
      to: path, around: corners.topLeft,
      end: CGPoint(x: bounds.minX + topLeft.width, y: bounds.minY))
    path.closeSubpath()
    return path
  }

  /// Adds a quarter ellipse from the path's current point to `end`, bulging
  /// toward `corner`. When the two points are the same, adds nothing.
  private static func addCorner(to path: CGMutablePath, around corner: CGPoint, end: CGPoint) {
    let start = path.currentPoint
    let distance = controlPointDistance
    let control1 = CGPoint(
      x: start.x + (corner.x - start.x) * distance,
      y: start.y + (corner.y - start.y) * distance
    )
    let control2 = CGPoint(
      x: end.x + (corner.x - end.x) * distance,
      y: end.y + (corner.y - end.y) * distance
    )
    path.addCurve(to: end, control1: control1, control2: control2)
  }
}

/// The four corners of a rectangle, named as they appear on screen with `y`
/// growing downward.
struct RectangleCorners {
  let topLeft: CGPoint
  let topRight: CGPoint
  let bottomRight: CGPoint
  let bottomLeft: CGPoint
}

extension CGRect {
  var corners: RectangleCorners {
    RectangleCorners(
      topLeft: CGPoint(x: minX, y: minY),
      topRight: CGPoint(x: maxX, y: minY),
      bottomRight: CGPoint(x: maxX, y: maxY),
      bottomLeft: CGPoint(x: minX, y: maxY)
    )
  }
}

import DisplayList
import Foundation
import StyleOutput

/// The equivalent path of a basic shape.
///
/// [Motion Path 1, section 3](https://drafts.csswg.org/motion-1/#basic-shape-paths)
struct OffsetShapes {
  /// The reference box.
  let box: Rectangle

  /// Where a shape whose position is left out is, or nil for its center.
  let startingPosition: Point?

  func path(of shape: BasicShape) -> MotionPath {
    switch shape {
    case .circle(let circle):
      let center = center(circle.position)
      return ellipse(center: center, radii: radii(of: circle, center: center))
    case .ellipse(let shape):
      let center = center(shape.position)
      return ellipse(center: center, radii: radii(of: shape, center: center))
    case .inset(let inset): return self.inset(inset)
    case .path(let path):
      return commands(path.commands, start: box.origin)
    case .polygon(let polygon):
      return self.polygon(polygon.vertices.map(point))
    case .shape(let shape):
      return commands(shape.commands, start: point(shape.start))
    }
  }

  /// `position` in the reference box, percentages being of its size.
  func point(_ position: BackgroundPosition) -> Point {
    Point(
      x: box.origin.x + position.horizontal.resolved(against: box.size.width),
      y: box.origin.y + position.vertical.resolved(against: box.size.height))
  }

  /// Where a shape or ray that is `at position` is.
  func center(_ position: BackgroundPosition?) -> Point {
    position.map(point) ?? startingPosition
      ?? Point(x: box.origin.x + box.size.width / 2, y: box.origin.y + box.size.height / 2)
  }

  // MARK: - Ellipses

  /// From the rightmost point, clockwise.
  private func ellipse(center: Point, radii: Size) -> MotionPath {
    var builder = MotionPathBuilder(at: Point(x: center.x + radii.width, y: center.y))
    builder.ellipse(center: center, radii: radii, start: 0, sweep: 360)
    builder.close()
    return builder.path
  }

  private func radii(of circle: CircleShape, center: Point) -> Size {
    switch circle.radius {
    case .extent(let extent):
      return RadialSize(
        shape: .circle, size: RadialGradient.Size(extent), center: center, box: box
      ).radii
    case .lengthPercentage(let radius):
      let used = max(0, radius.resolved(against: directionAgnosticSize))
      return Size(width: used, height: used)
    }
  }

  private func radii(of ellipse: EllipseShape, center: Point) -> Size {
    func radius(_ radius: ShapeRadius, _ side: KeyPath<Size, Double>) -> Double {
      switch radius {
      case .extent(let extent):
        RadialSize(shape: .ellipse, size: RadialGradient.Size(extent), center: center, box: box)
          .radii[keyPath: side]
      case .lengthPercentage(let radius):
        max(0, radius.resolved(against: box.size[keyPath: side]))
      }
    }
    return Size(
      width: radius(ellipse.horizontalRadius, \.width),
      height: radius(ellipse.verticalRadius, \.height))
  }

  /// "sqrt(width² + height²) / sqrt(2)", which percentages with no
  /// direction are of.
  private var directionAgnosticSize: Double {
    hypot(box.size.width, box.size.height) / 2.squareRoot()
  }

  // MARK: - Lines

  private func polygon(_ vertices: [Point]) -> MotionPath {
    guard let first = vertices.first else { return MotionPath(start: box.origin) }
    var builder = MotionPathBuilder(at: first)
    for vertex in vertices.dropFirst() { builder.line(to: vertex) }
    builder.close()
    return builder.path
  }

  private func inset(_ shape: InsetShape) -> MotionPath {
    let size = box.size
    var left = shape.left.resolved(against: size.width)
    var right = shape.right.resolved(against: size.width)
    var top = shape.top.resolved(against: size.height)
    var bottom = shape.bottom.resolved(against: size.height)
    // Insets that cross are scaled down until they meet (CSS Shapes 1,
    // section 3.1).
    if left + right > size.width {
      let factor = size.width / (left + right)
      left *= factor
      right *= factor
    }
    if top + bottom > size.height {
      let factor = size.height / (top + bottom)
      top *= factor
      bottom *= factor
    }
    let rectangle = Rectangle(
      left: box.origin.x + left, top: box.origin.y + top, width: size.width - left - right,
      height: size.height - top - bottom)
    let corners = CornerRadii(corners: shape.corners, percentagesOf: size, fitting: rectangle.size)
    return rounded(rectangle, corners)
  }

  /// A rectangle's outline from the left end of its straight top edge,
  /// clockwise.
  func rounded(_ rectangle: Rectangle, _ corners: CornerRadii) -> MotionPath {
    let left = rectangle.origin.x
    let top = rectangle.origin.y
    let right = left + rectangle.size.width
    let bottom = top + rectangle.size.height
    var builder = MotionPathBuilder(at: Point(x: left + corners.topLeft.width, y: top))
    func corner(_ radii: Size, center: Point, from start: Double) {
      guard radii.width > 0, radii.height > 0 else { return }
      builder.ellipse(center: center, radii: radii, start: start, sweep: 90)
    }
    builder.line(to: Point(x: right - corners.topRight.width, y: top))
    corner(
      corners.topRight,
      center: Point(x: right - corners.topRight.width, y: top + corners.topRight.height),
      from: -90)
    builder.line(to: Point(x: right, y: bottom - corners.bottomRight.height))
    corner(
      corners.bottomRight,
      center: Point(x: right - corners.bottomRight.width, y: bottom - corners.bottomRight.height),
      from: 0)
    builder.line(to: Point(x: left + corners.bottomLeft.width, y: bottom))
    corner(
      corners.bottomLeft,
      center: Point(x: left + corners.bottomLeft.width, y: bottom - corners.bottomLeft.height),
      from: 90)
    builder.line(to: Point(x: left, y: top + corners.topLeft.height))
    corner(
      corners.topLeft,
      center: Point(x: left + corners.topLeft.width, y: top + corners.topLeft.height), from: 180)
    builder.close()
    return builder.path
  }

  private func commands(_ commands: [ShapeCommand], start: Point) -> MotionPath {
    var drawing = ShapeCommandDrawing(box: box, start: start)
    for command in commands { drawing.draw(command) }
    return drawing.path
  }
}

extension RadialGradient.Size {
  /// The same extent, as a radial gradient names it.
  init(_ extent: RadialExtent) {
    self =
      switch extent {
      case .closestCorner: .closestCorner
      case .closestSide: .closestSide
      case .farthestCorner: .farthestCorner
      case .farthestSide: .farthestSide
      }
  }
}

import DisplayList
import Foundation
import StyleOutput

/// The line a `ray()` is.
///
/// [Motion Path 1, section 2.1.1](https://drafts.csswg.org/motion-1/#ray-function)
struct OffsetRayLine {
  let ray: OffsetRay
  let shapes: OffsetShapes

  /// The box that moves, whose size `contain` shortens the line by.
  let borderBox: Rectangle

  /// Where `distance` along the ray is, percentages being of its length.
  /// A ray goes on past both its ends; one that contains the box does not.
  func position(at distance: LengthPercentage) -> MotionPath.Position {
    let start = shapes.center(ray.position)
    // A bearing: 0 is up.
    let degrees = ray.degrees - 90
    let across = cos(degrees * .pi / 180)
    let down = sin(degrees * .pi / 180)
    let length = length(from: start, across: across, down: down)
    var used = distance.resolved(against: length)
    if ray.contains { used = min(max(used, 0), length) }
    return MotionPath.Position(
      point: Point(x: start.x + across * used, y: start.y + down * used), degrees: degrees)
  }

  private func length(from start: Point, across: Double, down: Double) -> Double {
    let extent: RadialGradient.Size? =
      switch ray.size {
      case .closestCorner: .closestCorner
      case .closestSide: .closestSide
      case .farthestCorner: .farthestCorner
      case .farthestSide: .farthestSide
      case .sides: nil
      }
    let whole =
      extent.map {
        RadialSize(shape: .circle, size: $0, center: start, box: shapes.box).radii.width
      } ?? lengthToSide(from: start, across: across, down: down)
    guard ray.contains else { return whole }
    return max(0, whole - max(borderBox.size.width, borderBox.size.height) / 2)
  }

  /// How far the edge of the box is; 0 from a point on it or outside.
  private func lengthToSide(from start: Point, across: Double, down: Double) -> Double {
    let box = shapes.box
    func toSide(_ step: Double, before: Double, after: Double) -> Double {
      if abs(step) < 1e-9 { return .infinity }
      return step > 0 ? after / step : before / -step
    }
    let left = start.x - box.origin.x
    let right = box.size.width - left
    let top = start.y - box.origin.y
    let bottom = box.size.height - top
    guard left > 0, right > 0, top > 0, bottom > 0 else { return 0 }
    return min(
      toSide(across, before: left, after: right), toSide(down, before: top, after: bottom))
  }
}

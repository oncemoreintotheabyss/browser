import DisplayList
import Foundation
import StyleOutput

/// A CSS gradient made into a display list gradient for one box: the
/// gradient line, ending shape, or center worked out from the box's size,
/// and the color stops placed on it.
///
/// [CSS Images 3, sections 3.1 to 3.5](https://drafts.csswg.org/css-images-3/#gradients),
/// [CSS Images 4, section 3.3](https://drafts.csswg.org/css-images-4/#conic-gradients).
/// Stops beyond the ends of the line move its ends to them, since the
/// display list's offsets run from 0 to 1.
struct GradientGeometry {
  let box: Rectangle

  /// The color `currentcolor` stands for.
  let currentColor: AbsoluteColor

  func gradient(_ gradient: ImageGradient) -> Gradient {
    switch gradient {
    case .conic(let conic): self.conic(conic)
    case .linear(let linear): self.linear(linear)
    case .radial(let radial): self.radial(radial)
    }
  }

  /// Section 3.1: the gradient line goes through the box's center at the
  /// gradient's angle, and is as long as `abs(W * sin(A)) + abs(H *
  /// cos(A))`, so its ends' perpendiculars pass through two corners. "to
  /// top right" and the other corners take the angle that makes the 50%
  /// line pass through the other two corners.
  private func linear(_ linear: LinearGradient) -> Gradient {
    let width = box.size.width
    let height = box.size.height
    let degrees: Double
    switch linear.direction {
    case .angle(let angle): degrees = angle
    case .toward(let horizontal, let vertical):
      let towardRight: Double = horizontal == .left ? -1 : 1
      let towardBottom: Double = vertical == .top ? -1 : 1
      degrees = atan2(towardRight * height, -towardBottom * width) * 180 / .pi
    }
    let direction = Self.direction(degrees: degrees)
    let length = abs(width * direction.x) + abs(height * direction.y)
    let center = Point(x: box.origin.x + width / 2, y: box.origin.y + height / 2)
    var list = stopList(linear.stops, length: length)
    if linear.isRepeating {
      list = list.repeated(covering: 0, 1)
    }
    let low = min(0, list.range.low)
    let high = max(1, list.range.high)
    func point(_ offset: Double) -> Point {
      Point(
        x: center.x + direction.x * length * (offset - 0.5),
        y: center.y + direction.y * length * (offset - 0.5))
    }
    return .linear(
      start: point(low), end: point(high), stops: list.normalized(from: low, to: high))
  }

  /// Section 3.2: the ending shape around the center, sized by keyword or
  /// radii; stops are along the horizontal radius (the ray).
  private func radial(_ radial: RadialGradient) -> Gradient {
    let center = point(at: radial.position)
    let radii = RadialSize(
      shape: radial.shape, size: radial.size, center: center, box: box
    ).radii
    var list = stopList(radial.stops, length: radii.width)
    if radial.isRepeating {
      list = list.repeated(covering: 0, 1)
    }
    // The ray starts at the center: stops before it are clamped there by
    // whoever rasters (a known small error at the center of a repeating
    // gradient whose first copy starts before it).
    let high = max(1, list.range.high)
    let scaled = Size(width: radii.width * high, height: radii.height * high)
    return .radial(center: center, radii: scaled, stops: list.normalized(from: 0, to: high))
  }

  /// CSS Images 4, section 3.3: stops around the center from the `from`
  /// angle, positions in turns.
  private func conic(_ conic: ConicGradient) -> Gradient {
    var list = GradientStopList(
      colors: conic.stops.map { color($0.color) }, positions: conic.stops.map(\.turns))
    if conic.isRepeating {
      list = list.repeated(covering: 0, 1)
    }
    return .conic(
      center: point(at: conic.position), startAngle: conic.from,
      stops: list.normalized(from: 0, to: 1))
  }

  /// The unit vector of an angle clockwise from up, in coordinates with `y`
  /// down: `(sin A, -cos A)`. Whole quarter turns are exact, so the common
  /// directions land on whole pixels.
  private static func direction(degrees: Double) -> (x: Double, y: Double) {
    let quarters = degrees / 90
    if quarters == quarters.rounded() {
      let exact: [(x: Double, y: Double)] = [(0, -1), (1, 0), (0, 1), (-1, 0)]
      return exact[((Int(quarters) % 4) + 4) % 4]
    }
    let radians = degrees * .pi / 180
    return (sin(radians), -cos(radians))
  }

  private func stopList(_ stops: [ColorStop], length: Double) -> GradientStopList {
    GradientStopList(
      colors: stops.map { color($0.color) },
      positions: stops.map { stop in
        stop.position.map { length > 0 ? $0.resolved(against: length) / length : 0 }
      })
  }

  /// A gradient's center: its position's percentages are of the box.
  private func point(at position: BackgroundPosition) -> Point {
    Point(
      x: box.origin.x + position.horizontal.resolved(against: box.size.width),
      y: box.origin.y + position.vertical.resolved(against: box.size.height))
  }

  private func color(_ color: StyleColor) -> Color {
    Color(color.resolved(currentColor: currentColor))
  }
}

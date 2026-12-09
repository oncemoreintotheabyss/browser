import CoreGraphics
import DisplayList
import Foundation

/// Gradient fills.
///
/// CoreGraphics interpolates colors without premultiplying them, so a fade
/// to a transparent color would pass through that color's (usually black)
/// components. The display list's gradients interpolate premultiplied, so
/// between two stops whose alphas differ, extra stops are added along the
/// premultiplied path (``GradientStops``), close enough that the rest of
/// the way is straight.
extension Painter {
  func fill(_ rectangle: Rectangle, gradient: Gradient) {
    let stops = GradientStops(gradient.stops)
    guard let first = stops.stops.first else { return }
    context.saveGState()
    defer { context.restoreGState() }
    context.clip(to: CGRect(rectangle))
    guard stops.stops.count > 1, let cgGradient = stops.coreGraphicsGradient else {
      context.setFillColor(first.color.coreGraphicsColor)
      context.fill(CGRect(rectangle))
      return
    }
    let extend: CGGradientDrawingOptions = [.drawsBeforeStartLocation, .drawsAfterEndLocation]
    switch gradient {
    case .linear(let start, let end, _):
      context.drawLinearGradient(
        cgGradient, start: CGPoint(start), end: CGPoint(end), options: extend)
    case .radial(let center, let radii, _):
      guard radii.width > 0, radii.height > 0 else {
        context.setFillColor(stops.stops[stops.stops.count - 1].color.coreGraphicsColor)
        context.fill(CGRect(rectangle))
        return
      }
      context.translateBy(x: center.x, y: center.y)
      context.scaleBy(x: radii.width, y: radii.height)
      context.drawRadialGradient(
        cgGradient, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 1,
        options: extend)
    case .conic(let center, let startAngle, _):
      // CSS's 0 degrees points up and angles grow clockwise. CoreGraphics'
      // angle 0 points along positive `x` and grows toward positive `y`,
      // which in the display list's coordinates (`y` down) is clockwise
      // too, so CSS's 0 is -90.
      CGContextDrawConicGradient(
        context, cgGradient, CGPoint(center), (startAngle - 90) * .pi / 180)
    }
  }
}

extension Gradient {
  var stops: [GradientStop] {
    switch self {
    case .conic(_, _, let stops), .linear(_, _, let stops), .radial(_, _, let stops): stops
    }
  }
}

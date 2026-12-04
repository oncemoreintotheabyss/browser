import CoreGraphics
import DisplayList

/// Solid fills.
extension Painter {
  func fill(_ rectangle: Rectangle, color: Color) {
    context.setFillColor(color.coreGraphicsColor)
    context.fill(CGRect(rectangle))
  }

  func fill(_ roundedRectangle: RoundedRectangle, color: Color) {
    context.setFillColor(color.coreGraphicsColor)
    context.addPath(RoundedRectanglePath(roundedRectangle).path)
    context.fillPath()
  }
}

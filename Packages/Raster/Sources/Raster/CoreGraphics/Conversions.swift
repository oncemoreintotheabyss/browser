import CoreGraphics
import DisplayList

extension CGPoint {
  init(_ point: Point) {
    self.init(x: point.x, y: point.y)
  }
}

extension CGSize {
  init(_ size: Size) {
    self.init(width: size.width, height: size.height)
  }
}

extension CGRect {
  init(_ rectangle: Rectangle) {
    self.init(origin: CGPoint(rectangle.origin), size: CGSize(rectangle.size))
  }
}

extension CGAffineTransform {
  init(_ transform: AffineTransform) {
    self.init(
      a: transform.scaleX,
      b: transform.shearY,
      c: transform.shearX,
      d: transform.scaleY,
      tx: transform.translationX,
      ty: transform.translationY
    )
  }
}

extension Color {
  /// The CoreGraphics color for this color. Every color space the display
  /// list defines today is sRGB.
  var coreGraphicsColor: CGColor {
    switch colorSpace {
    case .srgb: CGColor(srgbRed: red, green: green, blue: blue, alpha: alpha)
    }
  }
}

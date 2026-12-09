/// One color of a ``Gradient`` and where it is.
///
/// Stops are in order of `offset`, which runs from 0 to 1; two stops at
/// the same offset make a sharp edge. Between two stops the color changes
/// smoothly from one to the other, interpolating the premultiplied sRGB
/// components, as CSS does for gradients written without a color space.
public struct GradientStop: Sendable, Hashable, Codable {
  public var offset: Double
  public var color: Color

  public init(offset: Double, color: Color) {
    self.offset = offset
    self.color = color
  }
}

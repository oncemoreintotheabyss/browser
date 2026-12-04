/// A 2D affine transform, mapping a point `(x, y)` to
///
///     x' = scaleX * x + shearX * y + translationX
///     y' = shearY * x + scaleY * y + translationY
///
/// In the order `scaleX, shearY, shearX, scaleY, translationX, translationY`
/// the six values are the arguments of CSS `matrix(a, b, c, d, e, f)` and the
/// fields `a, b, c, d, tx, ty` of CoreGraphics' `CGAffineTransform`.
public struct AffineTransform: Sendable, Hashable, Codable {
  /// The transform that leaves every point where it is.
  public static let identity = Self(
    scaleX: 1,
    shearY: 0,
    shearX: 0,
    scaleY: 1,
    translationX: 0,
    translationY: 0
  )

  /// How much of the input `x` goes into the output `x` (`a`).
  public var scaleX: Double

  /// How much of the input `x` goes into the output `y` (`b`).
  public var shearY: Double

  /// How much of the input `y` goes into the output `x` (`c`).
  public var shearX: Double

  /// How much of the input `y` goes into the output `y` (`d`).
  public var scaleY: Double

  /// The amount added to the output `x` (`e`, `tx`).
  public var translationX: Double

  /// The amount added to the output `y` (`f`, `ty`).
  public var translationY: Double

  /// Creates a transform from its six values, in the order of CSS
  /// `matrix()`.
  public init(
    scaleX: Double,
    shearY: Double,
    shearX: Double,
    scaleY: Double,
    translationX: Double,
    translationY: Double
  ) {
    self.scaleX = scaleX
    self.shearY = shearY
    self.shearX = shearX
    self.scaleY = scaleY
    self.translationX = translationX
    self.translationY = translationY
  }
}

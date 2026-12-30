import DisplayList
import StyleOutput

extension TransformMatrix {
  static func translation(across: Double, down: Double) -> Self {
    Self(m11: 1, m12: 0, m21: 0, m22: 1, m41: across, m42: down)
  }

  /// This matrix with `origin` as its transform origin.
  func about(_ origin: Point) -> Self {
    Self.translation(across: origin.x, down: origin.y).multiplied(by: self)
      .multiplied(by: .translation(across: -origin.x, down: -origin.y))
  }

  /// Whether it keeps the plane a plane: a box drawn through a matrix that
  /// does not is not displayed.
  ///
  /// [CSS Transforms 1, section 7](https://drafts.csswg.org/css-transforms-1/#transform-function-lists)
  var isInvertible: Bool {
    let determinant = m11 * m22 - m12 * m21
    return determinant.isFinite && determinant != 0 && m41.isFinite && m42.isFinite
  }

  var affineTransform: AffineTransform {
    AffineTransform(
      scaleX: m11, shearY: m12, shearX: m21, scaleY: m22, translationX: m41, translationY: m42)
  }
}

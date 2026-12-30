import Foundation

extension TransformFunction {
  /// The matrix the function stands for, on an element whose reference box
  /// is `referenceWidth` by `referenceHeight` pixels: percentages of a
  /// translation are of those.
  ///
  /// [CSS Transforms 1, section 12](https://drafts.csswg.org/css-transforms-1/#mathematical-description)
  public func matrix(referenceWidth: Double, referenceHeight: Double) -> TransformMatrix {
    switch self {
    case .matrix(let matrix):
      return matrix
    case .rotate(let degrees):
      let radians = degrees * .pi / 180
      return TransformMatrix(
        m11: cos(radians), m12: sin(radians), m21: -sin(radians), m22: cos(radians), m41: 0,
        m42: 0)
    case .scale(let horizontal, let vertical):
      return TransformMatrix(m11: horizontal, m12: 0, m21: 0, m22: vertical, m41: 0, m42: 0)
    case .skew(let horizontal, let vertical):
      return TransformMatrix(
        m11: 1, m12: tan(vertical * .pi / 180), m21: tan(horizontal * .pi / 180), m22: 1, m41: 0,
        m42: 0)
    case .translate(let horizontal, let vertical):
      return TransformMatrix(
        m11: 1, m12: 0, m21: 0, m22: 1, m41: horizontal.resolved(against: referenceWidth),
        m42: vertical.resolved(against: referenceHeight))
    }
  }
}

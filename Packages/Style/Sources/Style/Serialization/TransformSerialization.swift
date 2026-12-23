import Foundation
import StyleOutput

/// `transform` as `getComputedStyle()` resolves it: `none`, or the list
/// multiplied out into one `matrix(a, b, c, d, e, f)` (CSS Transforms 1,
/// section 8, and CSSOM's resolved value of `transform`).
///
/// A translation's percentage needs the element's reference box, which
/// only layout knows; it is resolved against a box of no size, so it
/// moves nothing.
enum TransformSerialization {
  static func computedValue(of functions: [TransformFunction]) -> String {
    guard !functions.isEmpty else { return "none" }
    let product = functions.reduce(TransformMatrix.identity) {
      $0.multiplied(by: Self.matrix(of: $1))
    }
    let entries = product.entries.map(number).joined(separator: ", ")
    return "matrix(\(entries))"
  }

  /// The matrix one function stands for: CSS Transforms 1, section 12.
  static func matrix(of function: TransformFunction) -> TransformMatrix {
    switch function {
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
        m11: 1, m12: 0, m21: 0, m22: 1, m41: horizontal.resolved(against: 0),
        m42: vertical.resolved(against: 0))
    }
  }

  /// A matrix entry as `ComputedValueSerialization` writes numbers, with
  /// what rounds to zero written `0`, never `-0`.
  private static func number(_ value: Double) -> String {
    let rounded = (value * 10_000).rounded() / 10_000
    return ComputedValueSerialization.number(rounded == 0 ? 0 : value)
  }
}

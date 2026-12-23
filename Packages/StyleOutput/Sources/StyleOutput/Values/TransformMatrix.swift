/// A 2D transformation matrix, `matrix(a, b, c, d, e, f)`, its entries
/// named as Geometry Interfaces 1's `DOMMatrix` names them: `a` is `m11`,
/// `b` `m12`, `c` `m21`, `d` `m22`, `e` `m41`, and `f` `m42`. A point
/// (x, y) goes to (m11 x + m21 y + m41, m12 x + m22 y + m42).
///
/// [CSS Transforms 1, section 12](https://drafts.csswg.org/css-transforms-1/#mathematical-description)
///
/// In JSON: the six numbers `[a, b, c, d, e, f]`.
public struct TransformMatrix: Sendable, Hashable {
  public var m11: Double
  public var m12: Double
  public var m21: Double
  public var m22: Double
  public var m41: Double
  public var m42: Double

  public init(m11: Double, m12: Double, m21: Double, m22: Double, m41: Double, m42: Double) {
    self.m11 = m11
    self.m12 = m12
    self.m21 = m21
    self.m22 = m22
    self.m41 = m41
    self.m42 = m42
  }

  /// The matrix that changes nothing.
  public static let identity = Self(m11: 1, m12: 0, m21: 0, m22: 1, m41: 0, m42: 0)

  /// The six entries in the order `matrix()` takes them.
  public var entries: [Double] { [m11, m12, m21, m22, m41, m42] }

  /// This matrix followed by `other` in a transform list: `self × other`,
  /// so `other` applies to a point first.
  public func multiplied(by other: Self) -> Self {
    Self(
      m11: m11 * other.m11 + m21 * other.m12,
      m12: m12 * other.m11 + m22 * other.m12,
      m21: m11 * other.m21 + m21 * other.m22,
      m22: m12 * other.m21 + m22 * other.m22,
      m41: m11 * other.m41 + m21 * other.m42 + m41,
      m42: m12 * other.m41 + m22 * other.m42 + m42)
  }
}

extension TransformMatrix: Codable {
  /// Reads `[a, b, c, d, e, f]`.
  public init(from decoder: any Decoder) throws {
    let container = try decoder.singleValueContainer()
    let numbers = try container.decode([Double].self)
    guard numbers.count == 6 else {
      throw DecodingError.dataCorruptedError(
        in: container, debugDescription: "A transform matrix has six numbers")
    }
    self.init(
      m11: numbers[0], m12: numbers[1], m21: numbers[2], m22: numbers[3], m41: numbers[4],
      m42: numbers[5])
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    var container = encoder.singleValueContainer()
    try container.encode(entries)
  }
}

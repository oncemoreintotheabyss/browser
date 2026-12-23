/// One 2D transform function of a computed `transform`, with lengths in
/// pixels and angles in degrees. The one-axis forms are their two-axis
/// function with the other axis left alone: `translateX(5px)` is
/// `translate(5px, 0px)`, `scaleY(2)` is `scale(1, 2)`, `skewX(10deg)` is
/// `skew(10deg, 0deg)`.
///
/// [CSS Transforms 1, section 9](https://drafts.csswg.org/css-transforms-1/#two-d-transform-functions)
///
/// In JSON: an object with one key, the function's name:
/// `{ "matrix": [a, b, c, d, e, f] }`, `{ "rotate": 45 }`,
/// `{ "scale": [x, y] }`, `{ "skew": [x, y] }`, or
/// `{ "translate": [x, y] }` with each a `LengthPercentage`.
public enum TransformFunction: Sendable, Hashable {
  case matrix(TransformMatrix)
  /// A clockwise rotation, in degrees.
  case rotate(degrees: Double)
  case scale(horizontal: Double, vertical: Double)
  /// Skews along the x and y axes, in degrees.
  case skew(horizontal: Double, vertical: Double)
  /// A percentage is of the size of the element's reference box.
  case translate(horizontal: LengthPercentage, vertical: LengthPercentage)
}

extension TransformFunction: Codable {
  private enum CodingKeys: String, CodingKey {
    case matrix
    case rotate
    case scale
    case skew
    case translate
  }

  /// Reads the form ``encode(to:)`` writes.
  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    if let matrix = try container.decodeIfPresent(TransformMatrix.self, forKey: .matrix) {
      self = .matrix(matrix)
    } else if let degrees = try container.decodeIfPresent(Double.self, forKey: .rotate) {
      self = .rotate(degrees: degrees)
    } else if let factors = try container.decodeIfPresent([Double].self, forKey: .scale) {
      let pair = try Self.pair(factors, in: container, forKey: .scale)
      self = .scale(horizontal: pair.horizontal, vertical: pair.vertical)
    } else if let angles = try container.decodeIfPresent([Double].self, forKey: .skew) {
      let pair = try Self.pair(angles, in: container, forKey: .skew)
      self = .skew(horizontal: pair.horizontal, vertical: pair.vertical)
    } else {
      let lengths = try container.decode([LengthPercentage].self, forKey: .translate)
      let pair = try Self.pair(lengths, in: container, forKey: .translate)
      self = .translate(horizontal: pair.horizontal, vertical: pair.vertical)
    }
  }

  /// Writes the function as an object with one key, its name.
  public func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    switch self {
    case .matrix(let matrix):
      try container.encode(matrix, forKey: .matrix)
    case .rotate(let degrees):
      try container.encode(degrees, forKey: .rotate)
    case .scale(let horizontal, let vertical):
      try container.encode([horizontal, vertical], forKey: .scale)
    case .skew(let horizontal, let vertical):
      try container.encode([horizontal, vertical], forKey: .skew)
    case .translate(let horizontal, let vertical):
      try container.encode([horizontal, vertical], forKey: .translate)
    }
  }

  private static func pair<Value>(
    _ values: [Value], in container: KeyedDecodingContainer<CodingKeys>, forKey key: CodingKeys
  ) throws -> (horizontal: Value, vertical: Value) {
    guard values.count == 2 else {
      throw DecodingError.dataCorruptedError(
        forKey: key, in: container, debugDescription: "expected two values, x and y")
    }
    return (values[0], values[1])
  }
}

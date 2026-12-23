/// The computed value of `scale`: `none`, or a factor for each axis, with
/// percentages already numbers and the factors left out filled in.
///
/// [CSS Transforms 2, section 5](https://drafts.csswg.org/css-transforms-2/#propdef-scale)
///
/// In JSON: `"none"`, or the three factors `[x, y, z]`.
public enum Scale: Sendable, Hashable {
  /// The keyword `none`: no scaling.
  case none

  /// Scaling along the x, y, and z axes. A `scale` with one factor scales
  /// x and y by it; one with two leaves z at 1.
  case factors(scaleX: Double, scaleY: Double, scaleZ: Double)
}

extension Scale: Codable {
  /// Reads `"none"` or `[x, y, z]`.
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      let factors = try decoder.singleValueContainer().decode([Double].self)
      guard factors.count == 3 else {
        throw DecodingError.dataCorrupted(
          DecodingError.Context(
            codingPath: decoder.codingPath, debugDescription: "A scale has three factors"))
      }
      self = .factors(scaleX: factors[0], scaleY: factors[1], scaleZ: factors[2])
      return
    }
    guard keyword == "none" else {
      throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
    }
    self = .none
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .none:
      try KeywordCoding.encode(keyword: "none", to: encoder)
    case .factors(let scaleX, let scaleY, let scaleZ):
      var container = encoder.singleValueContainer()
      try container.encode([scaleX, scaleY, scaleZ])
    }
  }
}

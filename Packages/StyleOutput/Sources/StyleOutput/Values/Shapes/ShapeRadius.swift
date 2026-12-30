/// A radius of `circle()` or `ellipse()`: `<length-percentage [0,∞]> |
/// <radial-extent>`.
///
/// [CSS Shapes 1, section 3.1](https://drafts.csswg.org/css-shapes-1/#typedef-shape-radius)
///
/// In JSON: a keyword (`"closest-side"`) or a ``LengthPercentage``.
public enum ShapeRadius: Sendable, Hashable {
  case extent(RadialExtent)
  case lengthPercentage(LengthPercentage)
}

/// `<radial-extent>`: as far as a side or corner of the reference box.
///
/// [CSS Images 3, section 3.2](https://drafts.csswg.org/css-images-3/#typedef-radial-extent)
public enum RadialExtent: String, Sendable, Hashable, Codable, CaseIterable {
  case closestCorner = "closest-corner"
  case closestSide = "closest-side"
  case farthestCorner = "farthest-corner"
  case farthestSide = "farthest-side"
}

extension ShapeRadius: Codable {
  /// Reads a keyword or a ``LengthPercentage``.
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      self = .lengthPercentage(try LengthPercentage(from: decoder))
      return
    }
    guard let extent = RadialExtent(rawValue: keyword) else {
      throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
    }
    self = .extent(extent)
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .extent(let extent): try extent.encode(to: encoder)
    case .lengthPercentage(let value): try value.encode(to: encoder)
    }
  }
}

/// The computed value of `row-gap` and `column-gap`.
///
/// [CSS Box Alignment 3, section 8](https://drafts.csswg.org/css-align-3/#gaps)
///
/// In JSON: `"normal"`, or a ``LengthPercentage``.
public enum Gap: Sendable, Hashable {
  /// `normal`: 0 in a flex container.
  case normal
  case lengthPercentage(LengthPercentage)
}

extension Gap: Codable {
  /// Reads `"normal"` or a ``LengthPercentage``.
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      self = .lengthPercentage(try LengthPercentage(from: decoder))
      return
    }
    guard keyword == "normal" else {
      throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
    }
    self = .normal
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .normal: try KeywordCoding.encode(keyword: "normal", to: encoder)
    case .lengthPercentage(let value): try value.encode(to: encoder)
    }
  }
}

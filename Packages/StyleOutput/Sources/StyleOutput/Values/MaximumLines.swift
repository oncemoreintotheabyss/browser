/// The computed value of `max-lines`.
///
/// [CSS Overflow 4, section 5.3](https://drafts.csswg.org/css-overflow-4/#max-lines)
///
/// In JSON: `"none"`, or a bare integer.
public enum MaximumLines: Sendable, Hashable {
  /// No limit on the lines before a region break.
  case none

  /// At most this many lines before a region break, at least 1.
  case integer(Int)
}

extension MaximumLines: Codable {
  /// Reads `"none"` or a bare integer.
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      self = .integer(try decoder.singleValueContainer().decode(Int.self))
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
    case .integer(let count):
      var container = encoder.singleValueContainer()
      try container.encode(count)
    }
  }
}

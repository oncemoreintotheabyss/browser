/// The computed value of `hyphenate-limit-lines`.
///
/// [CSS Text 4, section 6.3.5](https://drafts.csswg.org/css-text-4/#hyphenate-line-limits)
///
/// In JSON: `"no-limit"`, or a bare integer.
public enum HyphenationLineLimit: Sendable, Hashable {
  /// Any number of consecutive lines may end with a hyphen.
  case noLimit

  /// At most this many consecutive lines may end with a hyphen.
  case integer(Int)
}

extension HyphenationLineLimit: Codable {
  /// Reads `"no-limit"` or a bare integer.
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      self = .integer(try decoder.singleValueContainer().decode(Int.self))
      return
    }
    guard keyword == "no-limit" else {
      throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
    }
    self = .noLimit
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .noLimit:
      try KeywordCoding.encode(keyword: "no-limit", to: encoder)
    case .integer(let count):
      var container = encoder.singleValueContainer()
      try container.encode(count)
    }
  }
}

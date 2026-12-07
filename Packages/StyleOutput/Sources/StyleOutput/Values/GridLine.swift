/// A computed grid placement property (`grid-row-start` and the others):
/// `auto`, a line number (negative counts from the end), or a span.
/// Named lines are not covered yet.
///
/// [CSS Grid Layout 2, section 8.3](https://drafts.csswg.org/css-grid-2/#line-placement)
///
/// In JSON: `"auto"`, a bare integer, or `{ "span": 2 }`.
public enum GridLine: Sendable, Hashable {
  case auto
  case line(Int)
  case span(Int)
}

extension GridLine: Codable {
  private enum CodingKeys: String, CodingKey {
    case span
  }

  /// Reads `"auto"`, an integer, or `{ "span": … }`.
  public init(from decoder: any Decoder) throws {
    if let keyword = KeywordCoding.keyword(from: decoder) {
      guard keyword == "auto" else {
        throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
      }
      self = .auto
      return
    }
    if let number = KeywordCoding.number(from: decoder) {
      self = .line(Int(number))
      return
    }
    let container = try decoder.container(keyedBy: CodingKeys.self)
    self = .span(try container.decode(Int.self, forKey: .span))
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .auto: try KeywordCoding.encode(keyword: "auto", to: encoder)
    case .line(let number):
      var container = encoder.singleValueContainer()
      try container.encode(number)
    case .span(let count):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(count, forKey: .span)
    }
  }
}

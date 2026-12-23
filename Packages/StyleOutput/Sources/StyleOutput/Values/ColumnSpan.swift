/// The computed value of `column-span`.
///
/// [CSS Multi-column Layout 2, section 6.1](https://drafts.csswg.org/css-multicol-2/#column-span)
///
/// In JSON: `"none"`, `"all"`, or a bare integer.
public enum ColumnSpan: Sendable, Hashable {
  /// The element does not span columns.
  case none

  /// The element spans every column.
  case all

  /// The element spans this many columns, at least 1.
  case integer(Int)
}

extension ColumnSpan: Codable {
  /// Reads `"none"`, `"all"`, or a bare integer.
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      self = .integer(try decoder.singleValueContainer().decode(Int.self))
      return
    }
    switch keyword {
    case "none": self = .none
    case "all": self = .all
    default: throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
    }
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .none:
      try KeywordCoding.encode(keyword: "none", to: encoder)
    case .all:
      try KeywordCoding.encode(keyword: "all", to: encoder)
    case .integer(let count):
      var container = encoder.singleValueContainer()
      try container.encode(count)
    }
  }
}

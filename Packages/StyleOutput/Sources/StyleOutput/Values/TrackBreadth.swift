/// A track's minimum or maximum sizing function: a length or percentage, a
/// flexible `fr` amount, or `min-content`, `max-content`, or `auto`.
///
/// [CSS Grid Layout 2, section 7.2.1](https://drafts.csswg.org/css-grid-2/#track-sizes)
///
/// In JSON: what ``LengthPercentage`` reads, `{ "fr": 1 }`, or the keyword.
public enum TrackBreadth: Sendable, Hashable {
  case length(LengthPercentage)
  /// A flexible breadth, in `fr`.
  case flex(Double)
  case minContent
  case maxContent
  case auto
}

extension TrackBreadth: Codable {
  private enum CodingKeys: String, CodingKey {
    case fraction = "fr"
  }

  /// Reads a keyword, `{ "fr": … }`, or a ``LengthPercentage``.
  public init(from decoder: any Decoder) throws {
    if let keyword = KeywordCoding.keyword(from: decoder) {
      switch keyword {
      case "auto": self = .auto
      case "max-content": self = .maxContent
      case "min-content": self = .minContent
      default: throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
      }
      return
    }
    if let container = try? decoder.container(keyedBy: CodingKeys.self),
      let fraction = try container.decodeIfPresent(Double.self, forKey: .fraction)
    {
      self = .flex(fraction)
      return
    }
    self = .length(try LengthPercentage(from: decoder))
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .length(let value): try value.encode(to: encoder)
    case .flex(let fraction):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(fraction, forKey: .fraction)
    case .minContent: try KeywordCoding.encode(keyword: "min-content", to: encoder)
    case .maxContent: try KeywordCoding.encode(keyword: "max-content", to: encoder)
    case .auto: try KeywordCoding.encode(keyword: "auto", to: encoder)
    }
  }
}

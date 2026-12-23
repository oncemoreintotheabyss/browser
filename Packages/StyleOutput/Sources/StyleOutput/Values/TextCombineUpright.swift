/// The computed value of `text-combine-upright`: `digits` keeps its
/// integer, 2 when left out.
///
/// [CSS Writing Modes 4, section 9.1](https://drafts.csswg.org/css-writing-modes-4/#text-combine-upright)
///
/// In JSON: `"none"`, `"all"`, or `{ "digits": 2 }`.
public enum TextCombineUpright: Sendable, Hashable {
  case none
  case all
  /// Runs of up to this many ASCII digits, from 2 to 4, are combined.
  case digits(Int)
}

extension TextCombineUpright: Codable {
  private enum CodingKeys: String, CodingKey {
    case digits
  }

  /// Reads `"none"`, `"all"`, or `{ "digits": … }`.
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      let container = try decoder.container(keyedBy: CodingKeys.self)
      self = .digits(try container.decode(Int.self, forKey: .digits))
      return
    }
    switch keyword {
    case "all": self = .all
    case "none": self = .none
    default: throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
    }
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .none: try KeywordCoding.encode(keyword: "none", to: encoder)
    case .all: try KeywordCoding.encode(keyword: "all", to: encoder)
    case .digits(let count):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(count, forKey: .digits)
    }
  }
}

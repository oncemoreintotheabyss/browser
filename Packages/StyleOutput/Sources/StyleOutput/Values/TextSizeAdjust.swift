/// The computed value of `text-size-adjust`: how much a browser may inflate
/// text to keep it legible on a small screen. Nothing inflates text yet.
///
/// [CSS Mobile Text Size Adjustment 1](https://drafts.csswg.org/css-size-adjust-1/#text-size-adjust)
///
/// In JSON: `"auto"`, `"none"`, or `{ "percent": 150 }`.
public enum TextSizeAdjust: Sendable, Hashable {
  /// The browser inflates text as it sees fit.
  case auto

  /// No inflation.
  case none

  /// Inflate by this percentage, at least 0.
  case percent(Double)
}

extension TextSizeAdjust: Codable {
  private enum CodingKeys: String, CodingKey {
    case percent
  }

  /// Reads `"auto"`, `"none"`, or `{ "percent": … }`.
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      let container = try decoder.container(keyedBy: CodingKeys.self)
      self = .percent(try container.decode(Double.self, forKey: .percent))
      return
    }
    switch keyword {
    case "auto": self = .auto
    case "none": self = .none
    default: throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
    }
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .auto:
      try KeywordCoding.encode(keyword: "auto", to: encoder)
    case .none:
      try KeywordCoding.encode(keyword: "none", to: encoder)
    case .percent(let percent):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(percent, forKey: .percent)
    }
  }
}

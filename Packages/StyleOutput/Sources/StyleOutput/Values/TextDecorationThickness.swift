/// The computed value of `text-decoration-thickness`.
///
/// [CSS Text Decoration 4, section 4.1](https://drafts.csswg.org/css-text-decor-4/#text-decoration-width-property):
/// `auto | from-font | <length-percentage>`. A percentage refers to 1em and
/// computes to an absolute length, so a length is CSS pixels here.
///
/// In JSON: `"auto"`, `"from-font"`, or a bare number of pixels.
public enum TextDecorationThickness: Sendable, Hashable {
  /// The user agent chooses.
  case auto

  /// The font's own underline thickness, when it says one.
  case fromFont

  /// A thickness in CSS pixels.
  case length(Double)
}

extension TextDecorationThickness: Codable {
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      self = .length(try decoder.singleValueContainer().decode(Double.self))
      return
    }
    switch keyword {
    case "auto": self = .auto
    case "from-font": self = .fromFont
    default: throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
    }
  }

  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .auto: try KeywordCoding.encode(keyword: "auto", to: encoder)
    case .fromFont: try KeywordCoding.encode(keyword: "from-font", to: encoder)
    case .length(let pixels):
      var container = encoder.singleValueContainer()
      try container.encode(pixels)
    }
  }
}

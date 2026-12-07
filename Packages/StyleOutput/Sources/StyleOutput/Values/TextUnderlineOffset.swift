/// The computed value of `text-underline-offset`.
///
/// [CSS Text Decoration 4, section 4.2](https://drafts.csswg.org/css-text-decor-4/#underline-offset):
/// `auto | <length-percentage>`. A percentage refers to 1em and computes to
/// an absolute length, so a length is CSS pixels here, measured from the
/// position `auto` would use (the font's underline position).
///
/// In JSON: `"auto"`, or a bare number of pixels.
public enum TextUnderlineOffset: Sendable, Hashable {
  /// The user agent chooses, from the font.
  case auto

  /// An offset in CSS pixels.
  case length(Double)
}

extension TextUnderlineOffset: Codable {
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      self = .length(try decoder.singleValueContainer().decode(Double.self))
      return
    }
    guard keyword == "auto" else {
      throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
    }
    self = .auto
  }

  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .auto: try KeywordCoding.encode(keyword: "auto", to: encoder)
    case .length(let pixels):
      var container = encoder.singleValueContainer()
      try container.encode(pixels)
    }
  }
}

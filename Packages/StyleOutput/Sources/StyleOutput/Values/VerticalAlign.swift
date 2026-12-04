/// The computed value of `vertical-align`. A percentage computes to a length
/// (it refers to the element's own `line-height`), so it is not a case.
///
/// [CSS 2, section 10.8.1](https://drafts.csswg.org/css2/#propdef-vertical-align)
///
/// In JSON: a keyword (`"baseline"`, `"text-top"`), or a bare number of CSS
/// pixels to raise the box by.
public enum VerticalAlign: Sendable, Hashable {
  case baseline
  case bottom

  /// Raised by this many CSS pixels above the baseline; negative lowers.
  case length(pixels: Double)

  case middle
  case sub
  case `super`
  case textBottom
  case textTop
  case top

  /// The CSS spelling of each keyword case, in alphabetical order.
  static let keywords: [(keyword: String, value: VerticalAlign)] = [
    ("baseline", .baseline),
    ("bottom", .bottom),
    ("middle", .middle),
    ("sub", .sub),
    ("super", .super),
    ("text-bottom", .textBottom),
    ("text-top", .textTop),
    ("top", .top),
  ]
}

extension VerticalAlign: Codable {
  /// Reads a keyword or a bare number of CSS pixels.
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      self = .length(pixels: try decoder.singleValueContainer().decode(Double.self))
      return
    }
    guard let entry = Self.keywords.first(where: { $0.keyword == keyword }) else {
      throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
    }
    self = entry.value
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    if case .length(let pixels) = self {
      var container = encoder.singleValueContainer()
      try container.encode(pixels)
    } else if let entry = Self.keywords.first(where: { $0.value == self }) {
      try KeywordCoding.encode(keyword: entry.keyword, to: encoder)
    }
  }
}

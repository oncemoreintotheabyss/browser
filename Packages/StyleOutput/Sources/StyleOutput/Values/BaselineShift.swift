/// The computed value of `baseline-shift`: how far a box is raised from
/// where its `alignment-baseline` puts it, or the line box edge it is
/// aligned to instead.
///
/// [CSS Inline 3](https://drafts.csswg.org/css-inline-3/#baseline-shift-property):
/// `<length-percentage> | sub | super | top | center | bottom`. A
/// percentage refers to the element's own `line-height` and stays a
/// percentage; Layout resolves it.
///
/// In JSON: a keyword (`"sub"`, `"top"`), or a length-percentage (`5`,
/// `{ "percent": 20 }`) to raise the box by.
public enum BaselineShift: Sendable, Hashable {
  /// Aligned to the bottom of the line box.
  case bottom

  /// Aligned to the middle of the line box.
  case center

  /// Raised by this much above where `alignment-baseline` puts it; negative
  /// lowers.
  case length(LengthPercentage)

  /// Lowered to the position for subscripts of the parent's box.
  case sub

  /// Raised to the position for superscripts of the parent's box.
  case `super`

  /// Aligned to the top of the line box.
  case top

  /// `0`: the initial value.
  public static let zero = Self.length(.length(pixels: 0))

  /// The CSS spelling of each keyword case, in alphabetical order.
  static let keywords: [(keyword: String, value: BaselineShift)] = [
    ("bottom", .bottom),
    ("center", .center),
    ("sub", .sub),
    ("super", .super),
    ("top", .top),
  ]
}

extension BaselineShift: Codable {
  /// Reads a keyword or a length-percentage.
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      self = .length(try LengthPercentage(from: decoder))
      return
    }
    guard let entry = Self.keywords.first(where: { $0.keyword == keyword }) else {
      throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
    }
    self = entry.value
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    if case .length(let length) = self {
      try length.encode(to: encoder)
    } else if let entry = Self.keywords.first(where: { $0.value == self }) {
      try KeywordCoding.encode(keyword: entry.keyword, to: encoder)
    }
  }
}

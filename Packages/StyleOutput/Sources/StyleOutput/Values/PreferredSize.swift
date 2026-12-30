/// The computed value of `width`, `height`, `min-width`, and `min-height`.
///
/// [CSS Box Sizing 3, section 3](https://drafts.csswg.org/css-sizing-3/#sizing-properties)
///
/// In JSON: `"auto"`, `"min-content"`, `"max-content"`, `"fit-content"`,
/// `"stretch"`, or a ``LengthPercentage``. `fit-content(<length-percentage>)`
/// and `stretch(<length-percentage>)` are not covered yet.
public enum PreferredSize: Sendable, Hashable {
  /// The keyword `auto`.
  case auto

  /// The keyword `fit-content`.
  case fitContent

  /// A length, a percentage, or a sum of both.
  case lengthPercentage(LengthPercentage)

  /// The keyword `max-content`.
  case maxContent

  /// The keyword `min-content`.
  case minContent

  /// The keyword `stretch`: the box fills its containing block.
  case stretch

  /// The value when it is not a keyword.
  public var lengthPercentage: LengthPercentage? {
    switch self {
    case .auto, .fitContent, .maxContent, .minContent, .stretch: nil
    case .lengthPercentage(let value): value
    }
  }

  /// An absolute length in CSS pixels.
  public static func length(pixels: Double) -> Self {
    .lengthPercentage(.length(pixels: pixels))
  }

  /// A percentage, where `100` means the whole reference length.
  public static func percentage(percent: Double) -> Self {
    .lengthPercentage(.percentage(percent: percent))
  }
}

extension PreferredSize: Codable {
  /// Reads a keyword or a ``LengthPercentage``.
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      self = .lengthPercentage(try LengthPercentage(from: decoder))
      return
    }
    switch keyword {
    case "auto": self = .auto
    case "fit-content": self = .fitContent
    case "max-content": self = .maxContent
    case "min-content": self = .minContent
    case "stretch": self = .stretch
    default: throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
    }
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .auto: try KeywordCoding.encode(keyword: "auto", to: encoder)
    case .fitContent: try KeywordCoding.encode(keyword: "fit-content", to: encoder)
    case .lengthPercentage(let value): try value.encode(to: encoder)
    case .maxContent: try KeywordCoding.encode(keyword: "max-content", to: encoder)
    case .minContent: try KeywordCoding.encode(keyword: "min-content", to: encoder)
    case .stretch: try KeywordCoding.encode(keyword: "stretch", to: encoder)
    }
  }
}

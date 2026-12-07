/// One layer's computed `background-size`.
///
/// [CSS Backgrounds 3, section 2.9](https://drafts.csswg.org/css-backgrounds-3/#background-size):
/// `[ <length-percentage [0,∞]> | auto ]{1,2} | cover | contain`. One
/// value sets the width and leaves the height `auto`. Percentages refer to
/// the background positioning area.
///
/// In JSON: `"cover"`, `"contain"`, or `[width, height]`, each `"auto"` or a
/// `<length-percentage>`.
public enum BackgroundSize: Sendable, Hashable {
  case contain
  case cover
  case explicit(width: LengthPercentageOrAuto, height: LengthPercentageOrAuto)

  /// `auto auto`: the initial value, the image's natural size.
  public static let auto = Self.explicit(width: .auto, height: .auto)
}

extension BackgroundSize: Codable {
  public init(from decoder: any Decoder) throws {
    if let keyword = KeywordCoding.keyword(from: decoder) {
      switch keyword {
      case "contain": self = .contain
      case "cover": self = .cover
      default: throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
      }
      return
    }
    let pair = try PairCoding.decode(LengthPercentageOrAuto.self, from: decoder)
    self = .explicit(width: pair.first, height: pair.second)
  }

  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .contain: try KeywordCoding.encode(keyword: "contain", to: encoder)
    case .cover: try KeywordCoding.encode(keyword: "cover", to: encoder)
    case .explicit(let width, let height): try PairCoding.encode(width, height, to: encoder)
    }
  }
}

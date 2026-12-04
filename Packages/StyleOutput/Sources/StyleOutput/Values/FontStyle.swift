/// The computed value of `font-style`.
///
/// [CSS Fonts 4, section 2.4](https://drafts.csswg.org/css-fonts-4/#font-style-prop)
///
/// In JSON: `"normal"`, `"italic"`, or `{ "oblique": 14 }`.
public enum FontStyle: Sendable, Hashable {
  /// The italic face.
  case italic

  /// The upright face.
  case normal

  /// A slanted face, by the angle of the slant. The keyword `oblique` alone
  /// is 14 degrees.
  case oblique(degrees: Double)
}

extension FontStyle: Codable {
  private enum CodingKeys: String, CodingKey {
    case oblique
  }

  /// Reads `"normal"`, `"italic"`, or `{ "oblique": … }`.
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      let container = try decoder.container(keyedBy: CodingKeys.self)
      self = .oblique(degrees: try container.decode(Double.self, forKey: .oblique))
      return
    }
    switch keyword {
    case "italic": self = .italic
    case "normal": self = .normal
    default: throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
    }
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .italic: try KeywordCoding.encode(keyword: "italic", to: encoder)
    case .normal: try KeywordCoding.encode(keyword: "normal", to: encoder)
    case .oblique(let degrees):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(degrees, forKey: .oblique)
    }
  }
}

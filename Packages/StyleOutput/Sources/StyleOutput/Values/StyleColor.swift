/// The computed value of a color property other than `color`: a color, or
/// the keyword `currentcolor`, which stays a keyword in the computed value
/// and is resolved by whoever uses it.
///
/// [CSS Color 4, section 6.2](https://drafts.csswg.org/css-color-4/#currentcolor-color)
///
/// In JSON: `"currentcolor"`, or an ``AbsoluteColor`` object.
public enum StyleColor: Sendable, Hashable {
  /// A color with every component known.
  case absolute(AbsoluteColor)

  /// The value of the element's own `color` property.
  case currentColor

  /// The keyword `transparent`.
  public static let transparent = Self.absolute(.transparent)

  /// The color to use on an element whose `color` computes to `currentColor`.
  public func resolved(currentColor: AbsoluteColor) -> AbsoluteColor {
    switch self {
    case .absolute(let color): color
    case .currentColor: currentColor
    }
  }
}

extension StyleColor: Codable {
  /// Reads `"currentcolor"` or an ``AbsoluteColor``.
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      self = .absolute(try AbsoluteColor(from: decoder))
      return
    }
    guard keyword == "currentcolor" else {
      throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
    }
    self = .currentColor
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .absolute(let color): try color.encode(to: encoder)
    case .currentColor: try KeywordCoding.encode(keyword: "currentcolor", to: encoder)
    }
  }
}

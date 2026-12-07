/// The computed value of `flex-basis`: `content`, or a preferred size as
/// `width` takes (`auto` uses the item's main size property).
///
/// [CSS Flexible Box Layout 1, section 7.3.3](https://drafts.csswg.org/css-flexbox-1/#flex-basis-property)
///
/// In JSON: `"content"`, or what ``PreferredSize`` reads.
public enum FlexBasis: Sendable, Hashable {
  case content
  case size(PreferredSize)

  /// `auto`, the initial value.
  public static let auto = Self.size(.auto)
}

extension FlexBasis: Codable {
  /// Reads `"content"` or a ``PreferredSize``.
  public init(from decoder: any Decoder) throws {
    if KeywordCoding.keyword(from: decoder) == "content" {
      self = .content
      return
    }
    self = .size(try PreferredSize(from: decoder))
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .content: try KeywordCoding.encode(keyword: "content", to: encoder)
    case .size(let size): try size.encode(to: encoder)
    }
  }
}

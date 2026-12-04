/// The computed value of `list-style-type`: what a list item's marker
/// shows when `::marker` has no `content` of its own.
///
/// Style already spells the marker out as a `::marker` node with its text,
/// so Layout needs this only to know that the item has a marker and how it
/// was made (a bullet such as `disc` hangs differently from a number).
///
/// [CSS Lists 3, section 3.4](https://drafts.csswg.org/css-lists-3/#text-markers)
///
/// In JSON: `"none"`, a counter style's name such as `"disc"` or
/// `"decimal"`, or `{ "string": "→ " }`.
public enum ListStyleType: Sendable, Hashable {
  /// A counter style, by name in ASCII lowercase: `disc`, `decimal`,
  /// `lower-roman`, and the other predefined ones.
  case counterStyle(String)
  /// No marker.
  case none
  /// The string itself is the marker.
  case string(String)

  /// `disc`, the initial value.
  public static let disc = Self.counterStyle("disc")
}

extension ListStyleType: Codable {
  private enum CodingKeys: String, CodingKey {
    case string
  }

  /// Reads `"none"`, a counter style's name, or `{ "string": … }`.
  public init(from decoder: any Decoder) throws {
    if let keyword = KeywordCoding.keyword(from: decoder) {
      self = keyword == "none" ? .none : .counterStyle(keyword)
      return
    }
    let container = try decoder.container(keyedBy: CodingKeys.self)
    self = .string(try container.decode(String.self, forKey: .string))
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .counterStyle(let name):
      try KeywordCoding.encode(keyword: name, to: encoder)
    case .none:
      try KeywordCoding.encode(keyword: "none", to: encoder)
    case .string(let text):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(text, forKey: .string)
    }
  }
}

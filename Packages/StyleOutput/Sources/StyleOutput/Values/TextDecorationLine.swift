/// The computed value of `text-decoration-line`: which lines are drawn.
///
/// [CSS Text Decoration 3, section 2.1](https://drafts.csswg.org/css-text-decor-3/#text-decoration-line-property):
/// `none | [ underline || overline || line-through || blink ]`. Conforming
/// user agents may not blink, but the value is kept as written.
///
/// In JSON: `"none"`, or a list of the keywords that are on, each once:
/// `["underline", "line-through"]`.
public struct TextDecorationLine: Sendable, Hashable {
  public var underline: Bool
  public var overline: Bool
  public var lineThrough: Bool
  public var blink: Bool

  /// No line: the initial value.
  public static let none = Self()

  public init(
    underline: Bool = false,
    overline: Bool = false,
    lineThrough: Bool = false,
    blink: Bool = false
  ) {
    self.underline = underline
    self.overline = overline
    self.lineThrough = lineThrough
    self.blink = blink
  }

  /// Whether no line is on.
  public var isNone: Bool { self == .none }

  /// The keywords that are on, in the order the grammar lists them.
  var keywords: [String] {
    [
      underline ? "underline" : nil,
      overline ? "overline" : nil,
      lineThrough ? "line-through" : nil,
      blink ? "blink" : nil,
    ].compactMap(\.self)
  }
}

extension TextDecorationLine: Codable {
  /// Reads `"none"` or a list of keywords, each at most once, at least one.
  public init(from decoder: any Decoder) throws {
    if let keyword = KeywordCoding.keyword(from: decoder) {
      guard keyword == "none" else {
        throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
      }
      self = .none
      return
    }
    let keywords = try decoder.singleValueContainer().decode([String].self)
    self.init()
    for keyword in keywords {
      switch keyword {
      case "blink" where !blink: blink = true
      case "line-through" where !lineThrough: lineThrough = true
      case "overline" where !overline: overline = true
      case "underline" where !underline: underline = true
      default: throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
      }
    }
    if isNone {
      throw DecodingError.dataCorrupted(
        .init(codingPath: decoder.codingPath, debugDescription: "an empty list is \"none\""))
    }
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    if isNone {
      return try KeywordCoding.encode(keyword: "none", to: encoder)
    }
    var container = encoder.singleValueContainer()
    try container.encode(keywords)
  }
}

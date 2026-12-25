/// The computed value of `white-space-trim`, the third longhand `white-space` sets: which
/// white space at the start and end of a box, and inside it, is removed.
///
/// [CSS Text 4, `white-space-trim`](https://drafts.csswg.org/css-text-4/#white-space-trim):
/// `none | discard-before || discard-after || discard-inner`. Nothing lays it out yet.
///
/// In JSON: `"none"`, or a list of the keywords that apply, each once, in the order the
/// grammar lists them: `["discard-before", "discard-inner"]`.
public struct WhiteSpaceTrim: Sendable, Hashable {
  public var discardBefore: Bool
  public var discardAfter: Bool
  public var discardInner: Bool

  /// Nothing trimmed: the initial value.
  public static let none = Self()

  public init(
    discardBefore: Bool = false, discardAfter: Bool = false, discardInner: Bool = false
  ) {
    self.discardBefore = discardBefore
    self.discardAfter = discardAfter
    self.discardInner = discardInner
  }

  /// Whether nothing is trimmed.
  public var isNone: Bool { self == .none }

  /// The keywords that apply, in the order the grammar lists them.
  public var keywords: [String] {
    [
      discardBefore ? "discard-before" : nil,
      discardAfter ? "discard-after" : nil,
      discardInner ? "discard-inner" : nil,
    ].compactMap(\.self)
  }
}

extension WhiteSpaceTrim: Codable {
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
      case "discard-after" where !discardAfter: discardAfter = true
      case "discard-before" where !discardBefore: discardBefore = true
      case "discard-inner" where !discardInner: discardInner = true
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

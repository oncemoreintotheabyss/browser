/// The computed value of `hyphenate-limit-chars`: the fewest characters a
/// hyphenated word has, and the fewest before and after the hyphen, each
/// nil for `auto`. The values left out are filled in: the third is the
/// second, and the second is `auto`.
///
/// [CSS Text 4, section 6.3.4](https://drafts.csswg.org/css-text-4/#propdef-hyphenate-limit-chars)
///
/// In JSON: the three limits, each an integer or `"auto"`.
public struct HyphenationCharacterLimits: Sendable, Hashable {
  /// `auto auto auto`, the initial value.
  public static let auto = Self(word: nil, before: nil, after: nil)

  public var word: Int?
  public var before: Int?
  public var after: Int?

  public init(word: Int?, before: Int?, after: Int?) {
    self.word = word
    self.before = before
    self.after = after
  }
}

extension HyphenationCharacterLimits: Codable {
  /// Reads `[word, before, after]`.
  public init(from decoder: any Decoder) throws {
    var container = try decoder.unkeyedContainer()
    word = try Self.limit(from: &container)
    before = try Self.limit(from: &container)
    after = try Self.limit(from: &container)
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    var container = encoder.unkeyedContainer()
    for limit in [word, before, after] {
      if let limit { try container.encode(limit) } else { try container.encode("auto") }
    }
  }

  private static func limit(from container: inout any UnkeyedDecodingContainer) throws -> Int? {
    if let limit = try? container.decode(Int.self) { return limit }
    let keyword = try container.decode(String.self)
    guard keyword == "auto" else {
      throw DecodingError.dataCorruptedError(
        in: container, debugDescription: "\"\(keyword)\" is not a character limit")
    }
    return nil
  }
}

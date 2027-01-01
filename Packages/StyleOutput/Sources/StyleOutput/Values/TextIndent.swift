/// The computed value of `text-indent`: how far lines start from the start
/// edge of their block container, and which lines.
///
/// [CSS Text 3, section 8.1](https://drafts.csswg.org/css-text-3/#text-indent-property)
///
/// In JSON the amount alone, in ``LengthPercentage``'s form (`20`), or with
/// keywords `{ "amount": 20, "keywords": ["hanging", "each-line"] }`.
public struct TextIndent: Sendable, Hashable {
  /// A percentage is of the block container's content width.
  public var amount: LengthPercentage

  /// Whether the lines after forced breaks count as first lines too.
  public var isEachLine: Bool

  /// Whether the lines indented are the ones that otherwise are not.
  public var isHanging: Bool

  public init(_ amount: LengthPercentage, isEachLine: Bool = false, isHanging: Bool = false) {
    self.amount = amount
    self.isEachLine = isEachLine
    self.isHanging = isHanging
  }

  /// `0`: the initial value.
  public static let zero = Self(.zero)

  /// The keywords set, in the order they are written.
  public var keywords: [String] {
    [(isHanging, "hanging"), (isEachLine, "each-line")].filter(\.0).map(\.1)
  }
}

extension TextIndent: Codable {
  private enum CodingKeys: String, CodingKey {
    case amount
    case keywords
  }

  /// Reads a length-percentage or `{ "amount": …, "keywords": [ … ] }`.
  public init(from decoder: any Decoder) throws {
    guard let container = try? decoder.container(keyedBy: CodingKeys.self),
      container.contains(.amount)
    else {
      self.init(try LengthPercentage(from: decoder))
      return
    }
    let keywords = try container.decode([String].self, forKey: .keywords)
    self.init(
      try container.decode(LengthPercentage.self, forKey: .amount),
      isEachLine: keywords.contains("each-line"), isHanging: keywords.contains("hanging"))
    guard Set(keywords) == Set(self.keywords) else {
      throw DecodingError.dataCorruptedError(
        forKey: .keywords, in: container, debugDescription: "Unknown text-indent keyword")
    }
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    guard !keywords.isEmpty else {
      try amount.encode(to: encoder)
      return
    }
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(amount, forKey: .amount)
    try container.encode(keywords, forKey: .keywords)
  }
}

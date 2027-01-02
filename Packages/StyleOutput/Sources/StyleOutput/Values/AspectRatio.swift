/// The computed value of `aspect-ratio`: the shape a box keeps when one of
/// its sizes is automatic.
///
/// [CSS Sizing 4, section 4.1](https://drafts.csswg.org/css-sizing-4/#aspect-ratio)
///
/// In JSON: `"auto"`, `[width, height]`, or `{ "auto": [width, height] }`
/// for a ratio that gives way to a replaced element's own.
public enum AspectRatio: Sendable, Hashable {
  /// The natural aspect ratio of a replaced element, and none for any other box.
  case auto

  /// `auto` with a ratio, for a box with no natural one.
  case autoOr(width: Double, height: Double)

  /// The ratio given, whatever the box holds.
  case ratio(width: Double, height: Double)

  /// The ratio of width to height that the value gives, or nil for none:
  /// "If the <ratio> is degenerate, the property instead behaves as auto",
  /// which one with a zero or an infinity is.
  public var specifiedRatio: Double? {
    switch self {
    case .auto: return nil
    case .autoOr(let width, let height), .ratio(let width, let height):
      guard width > 0, height > 0, width.isFinite, height.isFinite else { return nil }
      return width / height
    }
  }

  /// The ratio a box prefers whose content has the natural ratio `natural`
  /// (nil for none).
  public func preferredRatio(natural: Double?) -> Double? {
    if case .ratio = self, let specifiedRatio { return specifiedRatio }
    return natural ?? specifiedRatio
  }
}

extension AspectRatio: Codable {
  private enum CodingKeys: String, CodingKey {
    case auto
  }

  /// Reads `"auto"`, `[width, height]`, or `{ "auto": [width, height] }`.
  public init(from decoder: any Decoder) throws {
    if let keyword = KeywordCoding.keyword(from: decoder) {
      guard keyword == "auto" else {
        throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
      }
      self = .auto
    } else if let container = try? decoder.container(keyedBy: CodingKeys.self) {
      let (width, height) = try Self.pair(
        container.decode([Double].self, forKey: .auto), in: decoder)
      self = .autoOr(width: width, height: height)
    } else {
      let (width, height) = try Self.pair([Double](from: decoder), in: decoder)
      self = .ratio(width: width, height: height)
    }
  }

  private static func pair(
    _ numbers: [Double], in decoder: any Decoder
  ) throws -> (width: Double, height: Double) {
    guard numbers.count == 2 else {
      throw DecodingError.dataCorrupted(
        DecodingError.Context(
          codingPath: decoder.codingPath, debugDescription: "A ratio is a width and a height"))
    }
    return (numbers[0], numbers[1])
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .auto:
      try KeywordCoding.encode(keyword: "auto", to: encoder)
    case .autoOr(let width, let height):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode([width, height], forKey: .auto)
    case .ratio(let width, let height):
      try [width, height].encode(to: encoder)
    }
  }
}

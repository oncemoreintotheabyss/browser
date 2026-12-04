/// A computed `<length-percentage> | auto`, the value of the margin and
/// inset properties.
///
/// In JSON: `"auto"`, or a ``LengthPercentage``.
public enum LengthPercentageOrAuto: Sendable, Hashable {
  /// The keyword `auto`.
  case auto

  /// A length, a percentage, or a sum of both.
  case lengthPercentage(LengthPercentage)

  /// The length zero.
  public static let zero = Self.lengthPercentage(.zero)

  /// The value when it is not `auto`.
  public var lengthPercentage: LengthPercentage? {
    switch self {
    case .auto: nil
    case .lengthPercentage(let value): value
    }
  }

  /// An absolute length in CSS pixels.
  public static func length(pixels: Double) -> Self {
    .lengthPercentage(.length(pixels: pixels))
  }

  /// A percentage, where `100` means the whole reference length.
  public static func percentage(percent: Double) -> Self {
    .lengthPercentage(.percentage(percent: percent))
  }
}

extension LengthPercentageOrAuto: Codable {
  /// Reads `"auto"` or a ``LengthPercentage``.
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      self = .lengthPercentage(try LengthPercentage(from: decoder))
      return
    }
    guard keyword == "auto" else {
      throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
    }
    self = .auto
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .auto: try KeywordCoding.encode(keyword: "auto", to: encoder)
    case .lengthPercentage(let value): try value.encode(to: encoder)
    }
  }
}

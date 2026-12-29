/// The computed value of `offset-position`: where a box's `offset-path`
/// starts when the path does not say. Nothing moves boxes along a path yet.
///
/// [Motion Path 1](https://drafts.csswg.org/motion-1/#offset-position-property)
///
/// In JSON: `"normal"`, `"auto"`, or a position as `[horizontal, vertical]`.
public enum OffsetPosition: Sendable, Hashable {
  /// The box has no offset starting position: `ray()` starts at the center
  /// of its containing block.
  case normal

  /// The box's own position.
  case auto

  /// A position in the containing block, as `background-position` has it.
  case position(BackgroundPosition)
}

extension OffsetPosition: Codable {
  /// Reads `"normal"`, `"auto"`, or `[horizontal, vertical]`.
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      self = .position(try BackgroundPosition(from: decoder))
      return
    }
    switch keyword {
    case "auto": self = .auto
    case "normal": self = .normal
    default: throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
    }
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .auto: try KeywordCoding.encode(keyword: "auto", to: encoder)
    case .normal: try KeywordCoding.encode(keyword: "normal", to: encoder)
    case .position(let position): try position.encode(to: encoder)
    }
  }
}

/// The computed value of `offset-anchor`: the point of a box that is put on
/// its `offset-path`. Nothing moves boxes along a path yet.
///
/// [Motion Path 1](https://drafts.csswg.org/motion-1/#offset-anchor-property)
///
/// In JSON: `"auto"`, or a position as `[horizontal, vertical]`.
public enum OffsetAnchor: Sendable, Hashable {
  /// The box's `offset-position`, or its center when that is `normal` or `auto`.
  case auto

  /// A point in the box, as `background-position` has it.
  case position(BackgroundPosition)
}

extension OffsetAnchor: Codable {
  /// Reads `"auto"` or `[horizontal, vertical]`.
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      self = .position(try BackgroundPosition(from: decoder))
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
    case .position(let position): try position.encode(to: encoder)
    }
  }
}

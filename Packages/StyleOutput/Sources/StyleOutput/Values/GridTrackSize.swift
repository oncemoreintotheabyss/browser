/// One track's sizing function in a computed `grid-template-columns`,
/// `grid-template-rows`, `grid-auto-columns`, or `grid-auto-rows`.
///
/// [CSS Grid Layout 2, section 7.2](https://drafts.csswg.org/css-grid-2/#track-sizing)
///
/// In JSON: a breadth as ``TrackBreadth`` writes it,
/// `{ "minmax": [min, max] }`, or `{ "fit-content": <length-percentage> }`.
public enum GridTrackSize: Sendable, Hashable {
  /// A single breadth, which is both the minimum and the maximum (`auto`
  /// is `minmax(auto, auto)` and a flexible `1fr` is `minmax(auto, 1fr)`,
  /// which layout applies).
  case breadth(TrackBreadth)
  /// `minmax(min, max)`.
  case minmax(minimum: TrackBreadth, maximum: TrackBreadth)
  /// `fit-content(<length-percentage>)`.
  case fitContent(LengthPercentage)

  /// `auto`, the initial value of `grid-auto-columns` and `grid-auto-rows`.
  public static let auto = Self.breadth(.auto)
}

extension GridTrackSize: Codable {
  private enum CodingKeys: String, CodingKey {
    case fitContent = "fit-content"
    case minmax
  }

  /// Reads a breadth, `{ "minmax": [min, max] }`, or `{ "fit-content": … }`.
  public init(from decoder: any Decoder) throws {
    if let container = try? decoder.container(keyedBy: CodingKeys.self) {
      if let pair = try container.decodeIfPresent([TrackBreadth].self, forKey: .minmax),
        pair.count == 2
      {
        self = .minmax(minimum: pair[0], maximum: pair[1])
        return
      }
      if let limit = try container.decodeIfPresent(LengthPercentage.self, forKey: .fitContent) {
        self = .fitContent(limit)
        return
      }
    }
    self = .breadth(try TrackBreadth(from: decoder))
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .breadth(let breadth):
      try breadth.encode(to: encoder)
    case .minmax(let minimum, let maximum):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode([minimum, maximum], forKey: .minmax)
    case .fitContent(let limit):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(limit, forKey: .fitContent)
    }
  }
}

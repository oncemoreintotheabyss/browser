/// The computed value of `scroll-snap-type`: whether a scroll container
/// snaps, along which axes, and how strictly. Nothing snaps yet.
///
/// [CSS Scroll Snap 1](https://drafts.csswg.org/css-scroll-snap-1/#scroll-snap-type)
///
/// In JSON: `"none"`, or `{ "axis": "x", "strictness": "mandatory" }`, the
/// strictness left out when it is `proximity`.
public enum ScrollSnapType: Sendable, Hashable {
  /// The container does not snap.
  case none

  /// The container snaps along `axis`, as strictly as `strictness` says.
  case snaps(axis: Axis, strictness: Strictness)

  /// The axes a container snaps along. Each raw value is the CSS keyword:
  /// `x` is the horizontal axis and `y` the vertical one.
  public enum Axis: String, Sendable, Hashable, Codable, CaseIterable {
    case block
    case both
    case horizontal = "x"
    case inline
    case pair
    case vertical = "y"
  }

  /// How strictly a container snaps. Each raw value is the CSS keyword.
  public enum Strictness: String, Sendable, Hashable, Codable, CaseIterable {
    case mandatory
    case proximity
  }
}

extension ScrollSnapType: Codable {
  private enum CodingKeys: String, CodingKey {
    case axis
    case strictness
  }

  /// Reads `"none"` or `{ "axis": …, "strictness": … }`.
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      let container = try decoder.container(keyedBy: CodingKeys.self)
      self = .snaps(
        axis: try container.decode(Axis.self, forKey: .axis),
        strictness: try container.decodeIfPresent(Strictness.self, forKey: .strictness)
          ?? .proximity)
      return
    }
    guard keyword == "none" else {
      throw KeywordCoding.unknown(keyword, for: Self.self, in: decoder)
    }
    self = .none
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    switch self {
    case .none:
      try KeywordCoding.encode(keyword: "none", to: encoder)
    case .snaps(let axis, let strictness):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(axis, forKey: .axis)
      if strictness != .proximity { try container.encode(strictness, forKey: .strictness) }
    }
  }
}

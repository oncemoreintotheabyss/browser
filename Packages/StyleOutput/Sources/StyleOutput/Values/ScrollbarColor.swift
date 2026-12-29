/// The computed value of `scrollbar-color`: the browser's own colors, or a
/// thumb and a track color. Nothing draws scrollbars from it yet.
///
/// [CSS Scrollbars Styling 1](https://drafts.csswg.org/css-scrollbars-1/#scrollbar-color)
///
/// In JSON: `"auto"`, or `{ "thumb": …, "track": … }` with a ``StyleColor``
/// for each.
public enum ScrollbarColor: Sendable, Hashable {
  /// The browser's default colors.
  case auto

  /// The thumb's color, then the track's.
  case colors(thumb: StyleColor, track: StyleColor)
}

extension ScrollbarColor: Codable {
  private enum CodingKeys: String, CodingKey {
    case thumb
    case track
  }

  /// Reads `"auto"` or `{ "thumb": …, "track": … }`.
  public init(from decoder: any Decoder) throws {
    guard let keyword = KeywordCoding.keyword(from: decoder) else {
      let container = try decoder.container(keyedBy: CodingKeys.self)
      self = .colors(
        thumb: try container.decode(StyleColor.self, forKey: .thumb),
        track: try container.decode(StyleColor.self, forKey: .track))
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
    case .auto:
      try KeywordCoding.encode(keyword: "auto", to: encoder)
    case .colors(let thumb, let track):
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(thumb, forKey: .thumb)
      try container.encode(track, forKey: .track)
    }
  }
}

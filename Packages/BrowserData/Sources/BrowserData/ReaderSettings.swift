/// How Reader mode draws articles: the same for every one of them.
public struct ReaderSettings: Codable, Equatable, Sendable {
  /// The kinds of font an article's text can be set in.
  public enum Font: String, CaseIterable, Codable, Sendable {
    case sansSerif
    case serif
  }

  private enum CodingKeys: String, CodingKey {
    case font
    case zoom
  }

  public var font: Font

  /// How large articles are drawn, 1 being their own size. It is apart from
  /// the zoom of each site in ``ZoomStore``.
  public var zoom: Double

  public init(font: Font = .serif, zoom: Double = 1) {
    self.font = font
    self.zoom = zoom
  }

  /// Reads settings saved by any version: a setting missing from what was
  /// saved takes its default.
  public init(from decoder: any Decoder) throws {
    let defaults = ReaderSettings()
    let container = try decoder.container(keyedBy: CodingKeys.self)
    font = try container.decodeIfPresent(Font.self, forKey: .font) ?? defaults.font
    zoom = try container.decodeIfPresent(Double.self, forKey: .zoom) ?? defaults.zoom
  }
}

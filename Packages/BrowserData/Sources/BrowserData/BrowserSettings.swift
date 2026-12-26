public import Foundation

/// The choices a person makes in the browser's settings.
public struct BrowserSettings: Codable, Equatable, Sendable {
  private enum CodingKeys: String, CodingKey {
    case drawers
    case flaggedPageCover
    case homeURL
    case reader
    case restoresLastSession
    case searchProvider
  }

  /// What a new window's first tab loads, or `nil` to start empty.
  public var homeURL: URL?

  /// Where address bar text that is not an address is sent.
  public var searchProvider: SearchProvider

  /// Whether launching the browser reopens the windows and tabs that were
  /// open when it last quit.
  public var restoresLastSession: Bool

  /// What the browser window's drawers offer and how they are drawn.
  public var drawers: DrawerSettings

  /// How a flagged page is hidden.
  public var flaggedPageCover: FlaggedPageCover

  /// How Reader mode draws articles.
  public var reader: ReaderSettings

  /// - Parameters:
  ///   - homeURL: Defaults to `https://example.com/`.
  ///   - searchProvider: Defaults to ``SearchProvider/duckDuckGo``.
  ///   - restoresLastSession: Defaults to `true`.
  ///   - drawers: Defaults to everything shown, in color.
  ///   - flaggedPageCover: Defaults to ``FlaggedPageCover/blur``.
  ///   - reader: Defaults to a serif font at its own size.
  public init(
    homeURL: URL? = URL(string: "https://example.com/"),
    searchProvider: SearchProvider = .duckDuckGo,
    restoresLastSession: Bool = true,
    drawers: DrawerSettings = DrawerSettings(),
    flaggedPageCover: FlaggedPageCover = .blur,
    reader: ReaderSettings = ReaderSettings()
  ) {
    self.homeURL = homeURL
    self.searchProvider = searchProvider
    self.restoresLastSession = restoresLastSession
    self.drawers = drawers
    self.flaggedPageCover = flaggedPageCover
    self.reader = reader
  }

  /// Reads settings saved by any version: a setting missing from what was
  /// saved, because it did not exist yet, takes its default.
  public init(from decoder: any Decoder) throws {
    let defaults = BrowserSettings()
    let container = try decoder.container(keyedBy: CodingKeys.self)
    homeURL =
      try container.contains(.homeURL)
      ? container.decodeIfPresent(URL.self, forKey: .homeURL) : defaults.homeURL
    searchProvider =
      try container.decodeIfPresent(SearchProvider.self, forKey: .searchProvider)
      ?? defaults.searchProvider
    restoresLastSession =
      try container.decodeIfPresent(Bool.self, forKey: .restoresLastSession)
      ?? defaults.restoresLastSession
    drawers =
      try container.decodeIfPresent(DrawerSettings.self, forKey: .drawers) ?? defaults.drawers
    flaggedPageCover =
      try container.decodeIfPresent(FlaggedPageCover.self, forKey: .flaggedPageCover)
      ?? defaults.flaggedPageCover
    reader =
      try container.decodeIfPresent(ReaderSettings.self, forKey: .reader) ?? defaults.reader
  }

  public func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(homeURL, forKey: .homeURL)
    try container.encode(searchProvider, forKey: .searchProvider)
    try container.encode(restoresLastSession, forKey: .restoresLastSession)
    try container.encode(drawers, forKey: .drawers)
    try container.encode(flaggedPageCover, forKey: .flaggedPageCover)
    try container.encode(reader, forKey: .reader)
  }
}

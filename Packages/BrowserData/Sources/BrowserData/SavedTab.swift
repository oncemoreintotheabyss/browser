public import Foundation

/// One tab of a ``SavedWindow``: what it was showing and with which engine.
public struct SavedTab: Codable, Equatable, Sendable {
  /// The address the tab was showing, or `nil` for an empty tab.
  public var url: URL?

  /// The tab's title, to show before the page has loaded again.
  public var title: String

  /// The `Engine.identifier` of the engine that rendered the tab.
  public var engineIdentifier: String

  public init(url: URL?, title: String, engineIdentifier: String) {
    self.url = url
    self.title = title
    self.engineIdentifier = engineIdentifier
  }
}

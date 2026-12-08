/// One script a test runs, in the order it runs.
public struct WPTScript: Equatable, Sendable {
  /// Where the script is, relative to the suite folder. An inline script has its page's path.
  public var path: String

  /// The script's text, or `nil` when its file is not in the suite folder, which happens when
  /// a package fetched only part of the suite.
  public var source: String?

  public init(path: String, source: String?) {
    self.path = path
    self.source = source
  }
}

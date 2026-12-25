public import DocumentLoader
public import EngineInterface

/// The engine this repo is building: DocumentLoader, Style, Layout, Paint,
/// and Raster behind `EngineInterface`. No scripts run.
public struct SwiftEngine: Engine {
  /// Stored by the app with every saved tab: never change it.
  public let identifier = "io.github.oncemoreintotheabyss.SwiftEngine"
  public let name = "Swift"
  public let symbolName: String? = nil

  /// How `http` and `https` addresses are fetched: by default the Fetch
  /// standard's fetch over Network.framework, which App Transport Security
  /// does not stop from loading plain `http`.
  let transport: any HTTPTransport

  /// A `FetchTransport` whose fetcher has no JavaScript syntax check gets JSParser's, for
  /// opaque-response blocking.
  public init(transport: any HTTPTransport = FetchTransport()) {
    guard var fetchTransport = transport as? FetchTransport,
      fetchTransport.fetcher.javaScriptSyntax == nil
    else {
      self.transport = transport
      return
    }
    fetchTransport.fetcher.javaScriptSyntax = JSParserSyntaxCheck()
    self.transport = fetchTransport
  }

  @MainActor
  public func makePage() -> any Page {
    SwiftPage(fetcher: DocumentFetcher(transport: transport))
  }
}

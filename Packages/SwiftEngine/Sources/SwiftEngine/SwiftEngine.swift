public import DocumentLoader
public import EngineInterface

/// The engine this repo is building: DocumentLoader, Style, Layout, Paint,
/// and Raster behind `EngineInterface`. No scripts run.
public struct SwiftEngine: Engine {
  /// Stored by the app with every saved tab: never change it.
  public let identifier = "io.github.oncemoreintotheabyss.SwiftEngine"
  public let name = "Swift"

  /// How `http` and `https` addresses are fetched.
  private let transport: any HTTPTransport

  public init(transport: any HTTPTransport = URLSessionTransport()) {
    self.transport = transport
  }

  @MainActor
  public func makePage() -> any Page {
    SwiftPage(fetcher: DocumentFetcher(transport: transport))
  }
}

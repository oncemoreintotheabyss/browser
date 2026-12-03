public import EngineInterface

/// The engine that renders with the system's WebKit.
public struct WebKitEngine: Engine {
  public let name = "WebKit"

  public init() {}

  @MainActor
  public func makePage() -> any Page {
    WebKitPage()
  }
}

public import EngineInterface

/// The engine that renders with the system's WebKit.
public struct WebKitEngine: Engine {
  /// Stored by the app with every saved tab: never change it.
  public let identifier = "io.github.oncemoreintotheabyss.WebKitEngine"
  public let name = "WebKit"
  public let symbolName: String? = "square.2.layers.3d.fill"

  public init() {}

  @MainActor
  public func makePage() -> any Page {
    WebKitPage()
  }
}

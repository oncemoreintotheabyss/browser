import EngineInterface

/// An engine that renders nothing, so view models can be tested without WebKit.
struct FakeEngine: Engine {
  /// Settable so a test can make two engines that share a name.
  var identifier = "test.BrowserUI.FakeEngine"
  var name = "Fake"
  var symbolName: String?

  func makePage() -> any Page {
    FakePage()
  }
}

import EngineInterface

/// An engine that renders nothing, so view models can be tested without WebKit.
struct FakeEngine: Engine {
  let name = "Fake"

  func makePage() -> any Page {
    FakePage()
  }
}

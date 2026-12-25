import EngineInterface

/// A second, trivial engine: its pages render "hello" whatever they are asked
/// to load. It is here to prove that a window can hold tabs from more than
/// one engine and that a tab can change engines.
struct HelloEngine: Engine {
  let identifier = "test.BrowserUI.HelloEngine"
  let name = "Hello"
  let symbolName: String? = nil

  func makePage() -> any Page {
    HelloPage()
  }
}

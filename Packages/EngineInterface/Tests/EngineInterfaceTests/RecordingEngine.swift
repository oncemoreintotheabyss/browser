import EngineInterface

/// A minimal engine, here to prove the contract can be conformed to and used
/// through `any Engine` without knowing the concrete type.
struct RecordingEngine: Engine {
  let identifier = "test.EngineInterface.RecordingEngine"
  let name = "Recording"

  func makePage() -> any Page {
    RecordingPage()
  }
}

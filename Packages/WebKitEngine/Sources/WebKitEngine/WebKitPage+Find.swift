import EngineInterface

extension WebKitPage {
  /// Find in page is not built yet in this engine: nothing is found.
  func find(_ text: String, direction: FindDirection) async -> FindResult {
    .none
  }

  func endFind() {}
}

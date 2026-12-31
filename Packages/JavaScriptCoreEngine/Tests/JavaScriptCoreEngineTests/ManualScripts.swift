import ScriptEngineInterface

/// The page's script elements as a test drives them: it keeps each preparation until the test
/// runs its script or fires its events.
@MainActor
final class ManualScripts: ScriptElementLoading {
  private(set) var preparations: [ScriptElementPreparation] = []

  func prepareScript(_ preparation: ScriptElementPreparation, in host: DocumentHost) {
    preparations.append(preparation)
  }

  /// The text content of each element prepared, in order.
  func childTexts(in host: DocumentHost) -> [String?] {
    preparations.map { host.tree.dom.textContent(of: $0.element) }
  }
}

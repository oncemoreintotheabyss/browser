import DOM
import DocumentParser
import ScriptEngineInterface
import Testing

/// Keeps the events it is told to fire, with the host's readiness as each fires.
@MainActor
private final class RecordingEvents: DocumentLoadEvents {
  let host: DocumentHost
  var events: [String] = []

  init(host: DocumentHost) {
    self.host = host
    host.loadEvents = self
  }

  func fireReadyStateChange() { record("readystatechange") }
  func fireDOMContentLoaded() { record("DOMContentLoaded") }
  func fireLoad() { record("load") }

  private func record(_ event: String) {
    events.append("\(event) \(host.readiness.rawValue)")
  }
}

/// Selectors that never parse: these tests do not match anything.
private struct NoSelectors: SelectorParsing {
  func parseSelectorList(_ text: String) throws(DOMError) -> any ElementSelector {
    throw .syntax
  }
}

/// Computed style with no properties.
private struct NoComputedStyle: ComputedStyleReading {
  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    ""
  }
}

@MainActor
@Suite struct DocumentReadinessTests {
  private let host = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())

  @Test func aDocumentNothingParsesIsComplete() {
    #expect(host.readiness == .complete)
  }

  @Test func aChangedReadinessFiresReadyStateChangeOnce() {
    let events = RecordingEvents(host: host)
    host.readiness = .loading
    host.readiness = .interactive
    host.readiness = .interactive

    #expect(events.events == ["readystatechange interactive"])
  }

  @Test func finishingTheLoadCompletesTheDocumentThenFiresLoad() {
    let events = RecordingEvents(host: host)
    host.readiness = .interactive
    host.finishLoading()

    #expect(
      events.events == [
        "readystatechange interactive", "readystatechange complete", "load complete",
      ])
  }

  @Test func theHostDoesNotKeepTheEventsAlive() {
    do { _ = RecordingEvents(host: host) }

    #expect(host.loadEvents == nil)
  }
}

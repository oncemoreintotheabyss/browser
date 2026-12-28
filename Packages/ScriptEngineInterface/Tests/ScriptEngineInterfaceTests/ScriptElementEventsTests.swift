import DOM
import DocumentParser
import ScriptEngineInterface
import Testing

/// Keeps the elements it is told to fire `error` at, as an engine's bindings would fire it.
@MainActor
private final class RecordingEvents: ScriptElementEvents {
  var errors: [NodeID] = []

  func fireError(at element: NodeID) {
    errors.append(element)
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
@Suite struct ScriptElementEventsTests {
  @Test func aHostHasNoScriptElementEventsUntilTheEngineGivesThem() {
    let host = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())

    #expect(host.scriptElementEvents == nil)
  }

  @Test func thePageFiresErrorThroughTheEventsTheEngineGave() {
    var tree = DocumentTree()
    let document = tree.parseDocument("<script src=blocked.js></script>")
    let script = tree.dom.elements(withTagName: "script", in: document)[0]
    let host = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())
    let events = RecordingEvents()
    host.scriptElementEvents = events

    host.scriptElementEvents?.fireError(at: script)

    #expect(events.errors == [script])
  }

  @Test func theHostDoesNotKeepTheEventsAlive() {
    let host = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())
    do {
      let events = RecordingEvents()
      host.scriptElementEvents = events
    }

    #expect(host.scriptElementEvents == nil)
  }
}

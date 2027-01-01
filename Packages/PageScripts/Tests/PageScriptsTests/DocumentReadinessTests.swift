import DOM
import DocumentParser
import PageScripts
import ScriptEngineInterface
import Testing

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

/// A realm that records each script it runs and each event it is told to fire, with the
/// document's readiness at the time.
@MainActor
private final class RecordingRealm: ScriptRealm, DocumentLoadEvents {
  let host: DocumentHost
  var steps: [String] = []

  init(host: DocumentHost) {
    self.host = host
    host.loadEvents = self
  }

  func runClassicScript(_ script: ScriptSource) throws(ScriptError) {
    record(script.url.hasSuffix(".js") ? script.text : "inline")
  }

  func fireReadyStateChange() { record("readystatechange") }
  func fireDOMContentLoaded() { record("DOMContentLoaded") }
  func fireLoad() { record("load") }

  private func record(_ step: String) { steps.append("\(step) \(host.readiness.rawValue)") }
}

@MainActor
@Suite struct DocumentReadinessTests {
  @Test func theDocumentIsInteractiveBeforeItsDeferredScriptsAndItsContentLoadedAfter() {
    let host = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())
    let realm = RecordingRealm(host: host)
    let external = ["async.js", "blocking.js", "deferred.js"].map {
      ($0, ScriptSource(text: $0, url: "https://example.org/\($0)"))
    }
    var runner = PageScriptRunner(
      realm: realm, documentURL: "https://example.org/script-kinds.html",
      externalScripts: Dictionary(uniqueKeysWithValues: external), reportError: { _ in },
      document: host)
    var tree = DocumentTree()
    _ = tree.parseDocument(
      Fixture.page("script-kinds.html"), isScriptingEnabled: true, scripts: &runner)
    #expect(Set(realm.steps) == ["inline loading", "blocking.js loading"])

    realm.steps = []
    runner.finishParsing(in: &tree)
    #expect(
      realm.steps == [
        "readystatechange interactive", "deferred.js interactive", "async.js interactive",
        "DOMContentLoaded interactive",
      ])
  }
}

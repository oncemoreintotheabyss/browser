import DOM
import DocumentParser
import PageScripts
import ScriptEngineInterface
import Testing

/// Selectors that never parse: these tests match nothing.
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

/// A realm that records, for each script it runs, how many `script` elements the document
/// host's tree holds: what a script reading the document would see.
@MainActor
private final class DocumentReadingRealm: ScriptRealm {
  let host: DocumentHost
  var scriptElementsSeen: [Int] = []

  init(host: DocumentHost) {
    self.host = host
  }

  func runClassicScript(_ script: ScriptSource) throws(ScriptError) {
    guard let document = host.document else {
      scriptElementsSeen.append(-1)
      return
    }
    scriptElementsSeen.append(host.tree.dom.elements(withTagName: "script", in: document).count)
  }
}

@MainActor
@Suite struct DocumentHostLendingTests {
  private let externalScripts = [
    "async.js": ScriptSource(text: "async", url: "https://example.org/async.js"),
    "blocking.js": ScriptSource(text: "blocking", url: "https://example.org/blocking.js"),
    "deferred.js": ScriptSource(text: "deferred", url: "https://example.org/deferred.js"),
  ]

  @Test func eachScriptSeesTheDocumentAsFarAsItIsParsed() {
    let host = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())
    let realm = DocumentReadingRealm(host: host)
    var runner = PageScriptRunner(
      realm: realm,
      documentURL: "https://example.org/script-kinds.html",
      externalScripts: externalScripts,
      reportError: { _ in },
      document: host
    )
    var tree = DocumentTree()
    _ = tree.parseDocument(
      Fixture.page("script-kinds.html"), isScriptingEnabled: true, scripts: &runner)
    runner.finishParsing(in: &tree)

    #expect(realm.scriptElementsSeen == [1, 4, 8, 9, 14, 15, 16, 16, 16])
  }

  @Test func theTreeComesBackFromTheHostAfterParsing() {
    let host = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())
    var runner = PageScriptRunner(
      realm: DocumentReadingRealm(host: host),
      documentURL: "https://example.org/script-kinds.html",
      externalScripts: externalScripts,
      reportError: { _ in },
      document: host
    )
    var tree = DocumentTree()
    let document = tree.parseDocument(
      Fixture.page("script-kinds.html"), isScriptingEnabled: true, scripts: &runner)
    runner.finishParsing(in: &tree)

    #expect(tree.dom.elements(withTagName: "script", in: document).count == 16)
  }

  @Test func theDocumentHasThePagesURLBeforeItsFirstScriptRuns() {
    let host = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())
    var runner = PageScriptRunner(
      realm: DocumentReadingRealm(host: host),
      documentURL: "https://example.org/script-kinds.html",
      externalScripts: externalScripts,
      reportError: { _ in },
      document: host
    )
    var tree = DocumentTree()
    let document = tree.parseDocument(
      Fixture.page("script-kinds.html"), isScriptingEnabled: true, scripts: &runner)

    #expect(tree.dom.url(of: document) == "https://example.org/script-kinds.html")
  }
}

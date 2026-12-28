import DOM
import DocumentParser
import ScriptEngineInterface
import Testing

/// Answers the nonces it was given, as an engine's bindings keep their elements' slots.
@MainActor
private final class FixedNonces: CryptographicNonces {
  var slots: [NodeID: String] = [:]

  func cryptographicNonce(of element: NodeID) -> String? {
    slots[element]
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
@Suite struct CryptographicNoncesTests {
  @Test func aHostHasNoNoncesUntilTheEngineGivesThem() {
    let host = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())

    #expect(host.cryptographicNonces == nil)
  }

  @Test func thePageReadsAHiddenNonceThroughTheNoncesTheEngineGave() {
    var tree = DocumentTree()
    let document = tree.parseDocument("<script nonce=abc></script><script></script>")
    let scripts = tree.dom.elements(withTagName: "script", in: document)
    let host = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())
    let nonces = FixedNonces()
    nonces.slots[scripts[0]] = "abc"
    host.cryptographicNonces = nonces

    #expect(host.cryptographicNonces?.cryptographicNonce(of: scripts[0]) == "abc")
    #expect(host.cryptographicNonces?.cryptographicNonce(of: scripts[1]) == nil)
  }

  @Test func theHostDoesNotKeepTheNoncesAlive() {
    let host = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())
    do {
      let nonces = FixedNonces()
      host.cryptographicNonces = nonces
    }

    #expect(host.cryptographicNonces == nil)
  }
}

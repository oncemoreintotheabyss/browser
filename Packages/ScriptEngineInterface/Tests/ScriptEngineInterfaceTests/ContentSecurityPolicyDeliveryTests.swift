import DOM
import DocumentParser
import ScriptEngineInterface
import Testing

/// Every document's policies came in a header, or none did: enough for an engine's tests of
/// nonce hiding. The page's own reads the document's CSP list.
@MainActor
final class FixedPolicyDelivery: ContentSecurityPolicyDelivery {
  let isHeaderDelivered: Bool

  init(isHeaderDelivered: Bool) {
    self.isHeaderDelivered = isHeaderDelivered
  }

  func hasHeaderDeliveredPolicy(document: NodeID, in tree: DOMTree) -> Bool {
    isHeaderDelivered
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
@Suite struct ContentSecurityPolicyDeliveryTests {
  @Test func aHostKnowsHowPoliciesCameOnlyWhenThePageTellsIt() {
    let without = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())
    let with = DocumentHost(
      selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      policyDelivery: FixedPolicyDelivery(isHeaderDelivered: true))

    #expect(without.policyDelivery == nil)
    #expect(with.policyDelivery != nil)
  }

  @Test func thePageGivesAHostAnotherWhenItsDocumentsPolicyContainerIsAnother() {
    let host = DocumentHost(
      selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      policyDelivery: FixedPolicyDelivery(isHeaderDelivered: false))
    let delivery = FixedPolicyDelivery(isHeaderDelivered: true)
    host.policyDelivery = delivery

    #expect(host.policyDelivery === delivery)
  }

  @Test func theAnswerIsForTheDocumentAsked() {
    var tree = DocumentTree()
    let document = tree.parseDocument("<p>text</p>")

    let header = FixedPolicyDelivery(isHeaderDelivered: true)
    let none = FixedPolicyDelivery(isHeaderDelivered: false)

    #expect(header.hasHeaderDeliveredPolicy(document: document, in: tree.dom))
    #expect(!none.hasHeaderDeliveredPolicy(document: document, in: tree.dom))
  }
}

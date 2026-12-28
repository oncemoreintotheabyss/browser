import DOM
import ScriptEngineInterface
import Testing

@MainActor
@Suite struct CryptographicNoncesTests {
  private func element(_ id: String, of page: DocumentPage) throws -> NodeID {
    let document = try #require(page.host.document)
    return try #require(page.host.tree.dom.element(withID: id, in: document))
  }

  @Test func thePageReadsTheNonceHidingEmptiedTheAttributeOf() throws {
    let page = DocumentPage("nonce.html", policyDelivery: HeaderPolicyDelivery())
    try page.run("cryptographic-nonces.js")
    let inserted = try element("inserted", of: page)

    #expect(page.messages == [""])
    #expect(page.host.cryptographicNonces?.cryptographicNonce(of: inserted) == "x")
  }

  @Test func aParsedElementNonceHidingReachedKeepsItsNonceInTheSlot() throws {
    let page = DocumentPage("nonce.html", policyDelivery: HeaderPolicyDelivery())
    try page.run("cryptographic-nonces.js")
    let parsed = try element("parsed", of: page)

    #expect(page.host.cryptographicNonces?.cryptographicNonce(of: parsed) == "parsed-nonce")
  }

  @Test func anElementNoChangeReachedHasNoSlot() throws {
    let page = DocumentPage(
      "nonce.html", policyDelivery: HeaderPolicyDelivery(isHeaderDelivered: false))
    try page.run("cryptographic-nonces.js")
    let parsed = try element("parsed", of: page)

    #expect(page.host.cryptographicNonces?.cryptographicNonce(of: parsed) == nil)
  }
}

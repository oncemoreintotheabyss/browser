import Testing

@MainActor
@Suite struct NonceTests {
  @Test func theNonceIsASlotTheContentAttributeSetsAndCloningCopies() throws {
    let page = DocumentPage("nonce.html")
    try page.run("nonce.js")

    #expect(
      page.messages == [
        "HTMLElement \"\" x null y x \"\"",
        "SVGElement \"\" x null y x \"\"",
        "MathMLElement \"\" x null y x \"\"",
        "parsed-nonce parsed-nonce changed",
        "false",
      ])
  }

  @Test func aDocumentWithAHeaderPolicyHidesTheNoncesOfElementsInsertedIntoIt() throws {
    let page = DocumentPage("nonce.html", policyDelivery: HeaderPolicyDelivery())
    try page.run("nonce-hiding.js")

    #expect(page.messages == ["x/ y/y parsed-nonce/ circle-nonce/ z/z"])
  }

  @Test func aDocumentWithoutOneKeepsThem() throws {
    let page = DocumentPage(
      "nonce.html", policyDelivery: HeaderPolicyDelivery(isHeaderDelivered: false))
    try page.run("nonce-hiding.js")

    #expect(page.messages == ["x/x y/y parsed-nonce/parsed-nonce circle-nonce/circle-nonce z/z"])
  }
}

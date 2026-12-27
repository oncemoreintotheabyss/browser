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
}

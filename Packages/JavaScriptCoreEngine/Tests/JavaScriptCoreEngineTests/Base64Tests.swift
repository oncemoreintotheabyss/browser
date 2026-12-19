import Testing

@MainActor
@Suite struct Base64Tests {
  @Test func atobAndBtoaGoThroughThePagesBase64() throws {
    let page = DocumentPage("bindings.html", base64: PageBase64())
    try page.run("base64.js")

    #expect(
      page.messages == [
        "function function",
        "aGk= //4= hi hi 254",
        "InvalidCharacterError InvalidCharacterError TypeError TypeError",
        "dW5kZWZpbmVk",
      ]
    )
  }

  @Test func withoutBase64AWindowHasNeither() throws {
    let page = DocumentPage("bindings.html")
    try page.run("base64-absent.js")

    #expect(page.messages == ["undefined undefined"])
  }
}

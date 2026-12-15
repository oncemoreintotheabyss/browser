import Testing

@MainActor
@Suite struct DOMExceptionTests {
  @Test func everyLegacyCodeHasItsConstantInCodeOrder() throws {
    let page = DocumentPage("bindings.html")
    try page.run("dom-exception-constants.js")

    #expect(
      page.messages == [
        "25 " + (1...25).map(String.init).joined(separator: ","),
        "2 10 16 21 10",
        "name,message,code TypeError",
      ]
    )
  }
}

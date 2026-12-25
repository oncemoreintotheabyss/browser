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

  @Test func quotaExceededErrorIsADOMExceptionWithItsQuotaAndRequested() throws {
    let page = DocumentPage("bindings.html")
    try page.run("quota-exceeded-error.js")

    #expect(
      page.messages == [
        "true true QuotaExceededError Too big 22 10 12",
        "true null null true",
        "RangeError RangeError RangeError TypeError 22",
      ]
    )
  }

  @Test func anExceptionsNameAndMessageAreOnlyOnItsPrototype() throws {
    let page = DocumentPage("bindings.html")
    try page.run("dom-exception-objects.js")

    #expect(
      page.messages == [
        "0 true true true [object DOMException] NotFoundError: gone 8",
        "Error null TypeError",
      ]
    )
  }
}

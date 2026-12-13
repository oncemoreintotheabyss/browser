import Testing

@MainActor
@Suite struct HeadersTests {
  @Test func headersKeepAListThroughThePagesRules() throws {
    let page = DocumentPage("bindings.html", headerRules: FakeHeaderRules())
    try page.run("headers.js")

    #expect(
      page.messages == [
        "two, three true null",
        "a=one b=two, three",
        "false [object Headers] [object Headers Iterator]",
        "TypeError TypeError TypeError TypeError",
      ]
    )
  }

  @Test func withoutHeaderRulesThereIsNoHeadersClass() throws {
    let page = DocumentPage("bindings.html")
    try page.run("no-headers.js")

    #expect(page.messages == ["undefined"])
  }
}

import Testing

@MainActor
@Suite struct URLPatternTests {
  @Test func aPatternIsThePagesAndMatchesThroughIt() throws {
    let page = DocumentPage("bindings.html", urlPatterns: PageURLPatterns())
    try page.run("url-pattern.js")

    #expect(
      page.messages == [
        "* /books/:id false [object URLPattern]",
        "true false",
        "1 https://example.com/books/123 /books/123 123 "
          + "{\"input\":\"https\",\"groups\":{\"0\":\"https\"}}",
        "example.org true true undefined",
        "true true [{\"pathname\":\"/a\"}]",
        "TypeError TypeError TypeError TypeError",
        "null function",
      ]
    )
  }

  @Test func withoutURLPatternsThereIsNoURLPatternClass() throws {
    let page = DocumentPage("bindings.html")
    try page.run("no-url-pattern.js")

    #expect(page.messages == ["undefined"])
  }
}

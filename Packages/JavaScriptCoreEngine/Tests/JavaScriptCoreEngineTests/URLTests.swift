import Testing

@MainActor
@Suite struct URLTests {
  @Test func aURLReadsAndSetsItsAttributesThroughThePagesParser() throws {
    let page = DocumentPage("bindings.html", urls: PageURLs(), forms: PageForms())
    try page.run("url.js")

    #expect(
      page.messages == [
        "https://user:pass@example.org:8080/b?c=1#d https://example.org:8080 https: user pass "
          + "example.org:8080 example.org 8080 /b ?c=1 #d",
        "http://example.com/p%20q?x=1#h example.com \"http://example.com/p%20q?x=1#h\"",
        "https://example.net/ https://example.net/ [object URL]",
        "true false true https://b/a null true",
        "TypeError TypeError TypeError TypeError TypeError https://example.net/",
        "/%EF%BF%BD true",
      ]
    )
  }

  @Test func aURLAndItsSearchParamsUpdateEachOther() throws {
    let page = DocumentPage("bindings.html", urls: PageURLs(), forms: PageForms())
    try page.run("url-search-params-linked.js")

    #expect(
      page.messages == [
        "true 1 2",
        "https://example.org/?a=1&b=2&c=x+y",
        "?b=%C3%A9&c=x+y",
        "?b=%C3%A9&c=x+y",
        "9 1",
        "?q ??q=1",
        "https://example.org/",
        "\"data:space  %20\"",
        "assigned true",
      ]
    )
  }

  @Test func withoutAURLParserOrFormEncodingsThereIsNoURLClass() throws {
    for page in [
      DocumentPage("bindings.html", forms: PageForms()),
      DocumentPage("bindings.html", urls: PageURLs()),
    ] {
      try page.run("no-url.js")

      #expect(page.messages == ["undefined"])
    }
  }
}

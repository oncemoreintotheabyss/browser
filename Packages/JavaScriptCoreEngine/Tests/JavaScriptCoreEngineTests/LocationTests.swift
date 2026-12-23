import Testing

@MainActor
@Suite struct LocationTests {
  @Test func locationReadsTheDocumentsURLThroughThePagesParser() throws {
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), url: "https://example.org:8443/a/b.html?q=1#top")
    try page.run("location.js")

    #expect(
      page.messages == [
        "https://example.org:8443/a/b.html?q=1#top https://example.org:8443 https: "
          + "example.org:8443 example.org 8443 /a/b.html ?q=1 #top",
        "https://example.org:8443/a/b.html?q=1#top true true [object Location]",
        "NotSupportedError NotSupportedError NotSupportedError NotSupportedError "
          + "NotSupportedError NotSupportedError https://example.org:8443/a/b.html?q=1#top",
        "TypeError",
      ]
    )
  }

  @Test func navigatingToAURLThatDoesNotParseThrowsASyntaxError() throws {
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), url: "https://example.org/a/b.html")
    try page.run("location-invalid.js")

    #expect(
      page.messages == [
        "SyntaxError SyntaxError SyntaxError SyntaxError https://example.org/a/b.html"
      ])
  }

  @Test func theDocumentsLocationIsItsWindowsAndItsReferrerThePages() throws {
    let page = DocumentPage("bindings.html", urls: PageURLs(), url: "https://example.org/a.html")
    page.host.referrer = "https://example.org/from.html"
    try page.run("document-location.js")

    #expect(
      page.messages == [
        "true https://example.org/a.html null", "\"https://example.org/from.html\" \"\"",
      ])
  }

  @Test func withoutAURLParserThereIsNoLocation() throws {
    let page = DocumentPage("bindings.html")
    try page.run("no-location.js")

    #expect(page.messages == ["undefined undefined"])
  }
}

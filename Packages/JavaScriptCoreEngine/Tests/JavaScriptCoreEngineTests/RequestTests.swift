import Testing

@MainActor
@Suite struct RequestTests {
  @Test func requestsResolveTheirURLAndKeepTheirInit() throws {
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(),
      url: "https://example.org/dir/page.html")
    try page.run("request.js")

    #expect(
      page.messages == [
        "POST https://example.org/dir/other.html cors about:client "
          + "text/plain;charset=UTF-8 1 [object Request]",
        "POST https://example.org/dir/other.html true",
        "TypeError TypeError TypeError TypeError TypeError TypeError",
        "301 https://example.org/dir/next.html",
        "text hi true true",
      ]
    )
  }

  @Test func aRequestsSignalFollowsTheOneItIsGiven() throws {
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(),
      url: "https://example.org/dir/page.html")
    try page.run("request-signal.js")

    #expect(
      page.messages == [
        "false true false",
        "true true why TypeError",
      ]
    )
  }
}

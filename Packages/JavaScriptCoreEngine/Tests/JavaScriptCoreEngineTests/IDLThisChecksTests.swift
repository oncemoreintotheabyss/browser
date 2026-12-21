import Testing

@MainActor
@Suite struct IDLThisChecksTests {
  @Test func promiseAttributesAndFetchRejectAWrongThisOrMissingArguments() throws {
    let page = DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: ManualFetcher(),
      url: "https://example.org/dir/page.html")
    try page.run("idl-this-checks.js")

    #expect(
      page.messages == ["TypeError", "TypeError TypeError TypeError TypeError TypeError TypeError"])
  }
}

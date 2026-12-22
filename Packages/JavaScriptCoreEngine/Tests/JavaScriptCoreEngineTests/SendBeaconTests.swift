import Testing

@MainActor
@Suite struct SendBeaconTests {
  private func makePage(fetcher: ManualFetcher) -> DocumentPage {
    DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: fetcher,
      url: "https://example.org/dir/page.html")
  }

  @Test func sendBeaconThrowsForAURLThatIsNotHTTPAndQueuesTheRest() throws {
    let fetcher = ManualFetcher()
    let page = makePage(fetcher: fetcher)
    try page.run("send-beacon.js")

    #expect(
      page.messages == ["TypeError TypeError true true false true [object Navigator] TypeError"])
    #expect(
      fetcher.requests.map(\.url) == [
        "https://example.org/dir/beacon", "https://example.org/text",
      ])
  }

  @Test func aBeaconIsACredentialedPostInNoCORSModeUnlessItsTypeIsNotSafelisted() throws {
    let fetcher = ManualFetcher()
    try makePage(fetcher: fetcher).run("send-beacon.js")

    let requests = fetcher.requests
    #expect(requests.map(\.method) == ["POST", "POST"])
    #expect(requests.map(\.credentials) == ["include", "include"])
    // The fake header rules safelist no Content-Type, so a typed body goes in mode "cors".
    #expect(requests.map(\.mode) == ["no-cors", "cors"])
    #expect(requests.map(\.body) == [[1, 2], Array("hi".utf8)])
  }

  @Test func beaconsInFlightShareTheKeepaliveQuotaAndAStreamThrows() throws {
    let fetcher = ManualFetcher()
    let page = makePage(fetcher: fetcher)
    try page.run("send-beacon-quota.js")
    fetcher.answer(0, with: nil)
    try page.run("send-beacon-quota-later.js")

    #expect(page.messages == ["true true false TypeError", "true"])
    #expect(
      fetcher.requests.map(\.url) == [
        "https://example.org/one", "https://example.org/two", "https://example.org/four",
      ])
  }

  @Test func sendBeaconReturnsFalseForAURLThePageBlocksAsMixedContent() throws {
    let fetcher = ManualFetcher()
    fetcher.mixedContentURLs = ["http://example.org/beacon"]
    let page = makePage(fetcher: fetcher)
    try page.run("send-beacon-mixed-content.js")

    #expect(page.messages == ["false true"])
    #expect(fetcher.requests.map(\.url) == ["https://example.org/beacon"])
  }

  @Test func withoutFetchNavigatorHasNoSendBeaconButItsFixedMembers() throws {
    let page = DocumentPage("bindings.html")
    try page.run("no-send-beacon.js")

    #expect(
      page.messages == [
        "object undefined",
        #"Mozilla Netscape MacIntel Gecko 20030107 Apple Computer, Inc. "" true"#,
      ])
  }
}

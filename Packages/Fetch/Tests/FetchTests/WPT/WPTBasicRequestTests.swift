import Testing

@testable import Fetch

/// web-platform-tests' `fetch/api/basic/request-referrer.any.js`, ported from its script at
/// commit 81d7e265a21b36ca4e752e6359d2024d8fffba78.
@Suite struct WPTBasicRequestTests {
  static func page(_ name: String) -> WPTPage {
    WPTPage(WPTBasicTests.directory + name)
  }

  /// `request-referrer.any.js`: `about:client` is the page, and a same-origin URL itself.
  @Test func requestReferrer() async throws {
    let page = Self.page("request-referrer.any.html")
    let foo = WPTPage.origin + WPTBasicTests.directory + "foo"
    let outcomes = [
      (
        "about:client referrer",
        try await Self.sendsReferrer("about:client", expected: page.url.serialized)
      ),
      ("url referrer", try await Self.sendsReferrer(foo, expected: foo)),
    ]
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/request-referrer.any.js").check(outcomes)
  }

  static func sendsReferrer(_ referrer: String, expected: String) async throws -> Bool {
    let page = page("request-referrer.any.html")
    let url = WPTBasicTests.resources + "inspect-headers.py?headers=referer"
    let response = await page.fetch(
      try #require(page.request(url, WPTRequestInit(referrer: referrer))))
    let sent = page.network.requests.last?.headerList.get("Referer")
    return !response.isNetworkError && sent == expected
  }
}

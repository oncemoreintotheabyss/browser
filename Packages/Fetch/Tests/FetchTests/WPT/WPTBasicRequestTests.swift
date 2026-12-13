import Testing

@testable import Fetch

/// web-platform-tests' `fetch/api/basic/` files that check what a request is made of, ported
/// from their scripts at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78: `request-head.any.js`,
/// `request-referrer.any.js`, and `request-headers-nonascii.any.js`.
@Suite struct WPTBasicRequestTests {
  static func page(_ name: String) -> WPTPage {
    WPTPage(WPTBasicTests.directory + name)
  }

  /// `request-head.any.js`: a `HEAD` request with a body is a `TypeError`.
  @Test func requestHead() throws {
    let requestInit = WPTRequestInit(method: "HEAD", body: .text("test"))
    let request = Self.page("request-head.any.html").request(".", requestInit)
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/request-head.any.js")
      .check([("Fetch with HEAD with body", request == nil)])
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

  /// `request-headers-nonascii.any.js`: header values with bytes above 0x7F are sent as they
  /// are.
  @Test func requestHeadersNonASCII() async throws {
    let page = Self.page("request-headers-nonascii.any.html")
    let url = WPTBasicTests.resources + "inspect-headers.py?headers=accept|x-test"
    let headers = [("Accept", "before-æøå-after"), ("X-Test", "before-ß-after")]
    let response = await page.fetch(
      try #require(page.request(url, WPTRequestInit(headers: headers))))
    let sent = page.network.requests.last?.headerList
    let passed =
      !response.isNetworkError && sent?.get("Accept") == "before-æøå-after"
      && sent?.get("X-Test") == "before-ß-after"
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/request-headers-nonascii.any.js")
      .check([("Non-ascii bytes in request headers", passed)])
  }
}

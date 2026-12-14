import Testing

@testable import Fetch

/// web-platform-tests' `fetch/api/basic/` files that check the response `fetch()` gives,
/// ported from their scripts at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78:
/// `mode-no-cors.sub.any.js` and `response-url.sub.any.js`.
@Suite struct WPTBasicResponseTests {
  /// `mode-no-cors.sub.any.js`: a same-origin response in "no-cors" mode is basic, any other
  /// is opaque, with nothing of the response showing.
  @Test func modeNoCORS() async throws {
    let top = "/fetch/api/resources/top.txt"
    let cases = [
      (WPTBasicTests.resources + "top.txt", false), (WPTPage.origin + top, false),
      (WPTCORSTests.httpsOrigin + top, true), ("http://web-platform.test:8001" + top, true),
    ]
    var outcomes: [(name: String, passed: Bool)] = []
    for (url, isOpaqueFiltered) in cases {
      let page = WPTPage(WPTBasicTests.directory + "mode-no-cors.sub.any.html")
      let requestInit = WPTRequestInit(mode: .noCORS)
      let input = url + "?pipe=header(x-is-filtered,value)"
      let response = await page.fetch(try #require(page.request(input, requestInit)))
      let header = response.headerList.get("x-is-filtered")
      let passed =
        isOpaqueFiltered
        ? response.status == 0 && response.statusMessage.isEmpty && response.url == nil
          && response.type == .opaque && header == nil
        : response.status == 200 && response.type == .basic && header == "value"
      outcomes.append(("Fetch \(url) with no-cors mode", passed))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/mode-no-cors.sub.any.js").check(outcomes)
  }

  /// `response-url.sub.any.js`: a response's URL is the request's, without its fragment.
  @Test func responseURL() async throws {
    let base = WPTPage.origin
    let cases = [
      (base + "/ada", base + "/ada"), (base + "/#", base + "/"), (base + "/#ada", base + "/"),
      (base + "#ada", base + "/"),
    ]
    var outcomes: [(name: String, passed: Bool)] = []
    for (fetched, expected) in cases {
      let page = WPTPage(WPTBasicTests.directory + "response-url.sub.any.html")
      let response = await page.fetch(try #require(page.request(fetched)))
      let url = response.url?.serialized(excludingFragment: true)
      outcomes.append(
        (
          "Testing response url getter with \(fetched)",
          !response.isNetworkError && url == expected
        ))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/response-url.sub.any.js").check(outcomes)
  }
}

import Testing

@testable import Fetch

/// web-platform-tests' `fetch/api/basic/` files about header values on the wire, ported from
/// their scripts at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78:
/// `header-value-combining.any.js`, `header-value-null-byte.any.js`, and
/// `request-headers-case.any.js`. The responses they fetch are `xhr/resources/`'s.
@Suite struct WPTBasicHeaderTests {
  static let page = "/fetch/api/basic/header-value-combining.any.html"

  /// `header-value-combining.any.js`: the values of a response header given on several lines
  /// are combined with `, `, empty ones included.
  @Test func headerValueCombining() async throws {
    let cases = [
      ("content-length", "0", "header-content-length"),
      ("content-length", "0, 0", "header-content-length-twice"),
      ("double-trouble", ", ", "headers-double-empty"),
      ("foo-test", "1, 2, 3", "headers-basic"),
      ("heya", ", \u{0B}\u{0C}, 1, , , 2", "headers-some-are-empty"),
      ("www-authenticate", "1, 2, 3, 4", "headers-www-authenticate"),
    ]
    var outcomes: [(name: String, passed: Bool)] = []
    for (name, expected, file) in cases {
      let page = WPTPage(Self.page)
      let url = "../../../xhr/resources/\(file).asis"
      let response = await page.fetch(try #require(page.request(url)))
      let outcomeName = Ratchet.escaped("response.headers.get('\(name)') expects \(expected)")
      outcomes.append((outcomeName, response.headerList.get(name) == expected))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/header-value-combining.any.js")
      .check(outcomes)
  }

  /// `header-value-null-byte.any.js`: a response header value with a NUL byte is a network
  /// error. Against wptserve's `parse-headers.py`.
  @Test(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
  func headerValueNullByte() async throws {
    let page = try WPTPage(
      "/fetch/api/basic/header-value-null-byte.any.html", server: try #require(WPTServer.current))
    let url = "../../../xhr/resources/parse-headers.py?my-custom-header=x%00x"
    let response = await page.fetch(try #require(page.request(url)))
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/header-value-null-byte.any.js")
      .check([("Ensure fetch() rejects null bytes in headers", response.isNetworkError)])
  }

  /// `request-headers-case.any.js`: request headers whose names differ only in case are sent
  /// as one, under the first one's name.
  @Test func requestHeadersCase() async throws {
    var outcomes: [(name: String, passed: Bool)] = []
    for (first, second) in [
      ("THIS-is-A-test", "THIS-IS-A-TEST"), ("THIS-IS-A-TEST", "THIS-is-A-test"),
    ] {
      let page = WPTPage("/fetch/api/basic/request-headers-case.any.html")
      let requestInit = WPTRequestInit(headers: [(first, "1"), (second, "2")])
      let response = await page.fetch(
        try #require(page.request("/xhr/resources/echo-headers.py", requestInit)))
      let sent =
        page.network.requests.last?.headerList.filter {
          HTTPByte.caseInsensitiveEquals($0.name, first)
        } ?? []
      let passed =
        !response.isNetworkError && sent.allSatisfy { $0.name == first }
        && sent.map(\.value).joined(separator: ", ") == "1, 2"
      outcomes.append(
        ("Multiple headers with the same name, different case (\(first) first)", passed))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/request-headers-case.any.js").check(outcomes)
  }
}

import Testing

@testable import Fetch

/// web-platform-tests' `fetch/api/basic/scheme-data.any.js` and `scheme-others.sub.any.js`,
/// ported from their scripts at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78: `data:` URLs
/// answer every method and mode with a basic 200, and schemes Fetch does not know are network
/// errors.
@Suite struct WPTSchemeTests {
  static let page = WPTBasicTests.directory + "scheme-data.any.html"
  static let body = "response's body"
  static let plain = "data:,response%27s%20body"
  static let ascii = "text/plain;charset=US-ASCII"

  /// One `checkFetchResponse(...)` call.
  struct DataCase {
    var url = plain
    var body = WPTSchemeTests.body
    var type = ascii
    var mode: RequestMode?
    var method: String?
  }

  static let dataCases = [
    DataCase(),
    DataCase(mode: .sameOrigin),
    DataCase(mode: .cors),
    DataCase(url: "data:text/plain;base64,cmVzcG9uc2UncyBib2R5", type: "text/plain"),
    DataCase(url: "data:image/png;base64,cmVzcG9uc2UncyBib2R5", type: "image/png"),
    DataCase(method: "POST"),
    DataCase(body: "", method: "HEAD"),
  ]

  @Test func schemeData() async throws {
    var outcomes: [(name: String, passed: Bool)] = []
    for testCase in Self.dataCases {
      let page = WPTPage(Self.page)
      let requestInit = WPTRequestInit(method: testCase.method, mode: testCase.mode ?? .cors)
      let response = await page.fetch(try #require(page.request(testCase.url, requestInit)))
      let bytes = try await response.body?.allBytes() ?? []
      let passed =
        response.status == 200 && response.statusMessage == "OK" && response.type == .basic
        && response.headerList.get("Content-Type") == testCase.type
        && String(decoding: bytes, as: UTF8.self) == testCase.body
      let method = testCase.method.map { "[\($0)] " } ?? ""
      let mode = testCase.mode.map { " (\($0.rawValue))" } ?? ""
      let name = "Fetching \(method)\(Self.shortened(testCase.url, to: 40)) is OK\(mode)"
      outcomes.append((name, passed))
    }
    let page = WPTPage(Self.page)
    let bad = "data:notAdataUrl.com"
    let response = await page.fetch(try #require(page.request(bad)))
    outcomes.append(
      ("Fetching [GET] \(Self.shortened(bad, to: 45)) is KO", response.isNetworkError))
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/scheme-data.any.js").check(outcomes)
  }

  static let otherSchemes = [
    "aaa", "cap", "cid", "dav", "dict", "dns", "geo", "im", "imap", "ipp", "ldap", "mailto",
    "nfs", "pop", "rtsp", "snmp",
  ]

  @Test func schemeOthers() async throws {
    var outcomes: [(name: String, passed: Bool)] = []
    for scheme in Self.otherSchemes {
      let page = WPTPage(WPTBasicTests.directory + "scheme-others.sub.any.html")
      let url = scheme + "://web-platform.test:8000/"
      let response = await page.fetch(try #require(page.request(url)))
      let name = "Fetching \(String(url.prefix(45))) is KO"
      outcomes.append((name, response.isNetworkError))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/scheme-others.sub.any.js").check(outcomes)
  }

  /// The test names' `url.substring(0, length)`, with `[...]` after a URL of 40 or more
  /// characters.
  static func shortened(_ url: String, to length: Int) -> String {
    String(url.prefix(length)) + (url.count >= 40 ? "[...]" : "")
  }
}

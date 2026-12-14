import Testing

@testable import Fetch

/// web-platform-tests' `fetch/api/basic/scheme-others.sub.any.js`, ported from its script at
/// commit 81d7e265a21b36ca4e752e6359d2024d8fffba78: schemes Fetch does not know are network
/// errors.
@Suite struct WPTSchemeTests {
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
}

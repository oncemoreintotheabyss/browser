import Foundation
import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// web-platform-tests' `data:` URL data, used as it is: `fetch/data-urls/resources/data-urls.json`
/// (run by `processing.any.js`) and `base64.json` (run by `base64.any.js`). Each input goes
/// through what `fetch(input)` does: the `Request` constructor parses it against the test
/// page's URL and refuses a URL with credentials (Fetch section 5.4, step 5.3), then fetch
/// runs in mode "cors". A `null` expectation means `fetch()` rejects.
@Suite struct WPTDataURLTests {
  static let page = WebURL("http://web-platform.test/fetch/data-urls/processing.any.html")

  @Test func dataURLs() async throws {
    let upstreamPath = "wpt/fetch/data-urls/resources/data-urls.json"
    var outcomes: [(name: String, passed: Bool)] = []
    for testCase in try Self.cases(upstreamPath) {
      guard let input = testCase[0] as? String else { continue }
      let expectedMIMEType = testCase[1] as? String
      let expectedBody = (testCase.count > 2 ? testCase[2] as? [Int] : nil)?.map(UInt8.init)
      let response = await Self.fetch(input)
      let passed =
        expectedMIMEType == nil
        ? response == nil
        : response?.contentType == expectedMIMEType && response?.body == expectedBody
      outcomes.append((Ratchet.escaped(input), passed))
    }
    try Ratchet(upstreamPath: upstreamPath).check(outcomes)
  }

  @Test func base64() async throws {
    let upstreamPath = "wpt/fetch/data-urls/resources/base64.json"
    var outcomes: [(name: String, passed: Bool)] = []
    for testCase in try Self.cases(upstreamPath) {
      guard let input = testCase[0] as? String else { continue }
      let expected = (testCase[1] as? [Int])?.map(UInt8.init)
      let response = await Self.fetch("data:;base64," + input)
      outcomes.append((Ratchet.escaped(input), response?.body == expected))
    }
    try Ratchet(upstreamPath: upstreamPath).check(outcomes)
  }

  /// What `fetch(input)` resolves with, as its `Content-Type` and body, or `nil` when it
  /// rejects.
  static func fetch(_ input: String) async -> (contentType: String?, body: [UInt8])? {
    guard let url = WebURL(input, base: page), !url.includesCredentials else { return nil }
    var request = Request(url: url)
    request.mode = .cors
    let response = await Fetcher(network: FixtureNetwork()).fetch(request)
    guard !response.isNetworkError, let body = try? await response.body?.allBytes() else {
      return nil
    }
    return (response.contentType, body)
  }

  static func cases(_ upstreamPath: String) throws -> [[Any]] {
    let path = String(upstreamPath.dropFirst("wpt/".count))
    let json = try JSONSerialization.jsonObject(with: Fixtures.wptData(path))
    return try #require(json as? [[Any]])
  }
}

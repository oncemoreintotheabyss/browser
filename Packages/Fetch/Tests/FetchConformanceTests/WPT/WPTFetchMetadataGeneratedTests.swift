import Foundation
import Testing
import WPTPageFetching

@testable import Fetch
@testable import FetchTestSupport

/// web-platform-tests' generated `fetch/metadata/generated/fetch.sub.html` and
/// `fetch.https.sub.html` at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78, which call only
/// `fetch()`: each `promise_test` is read from the page's script (`FetchMetadataPromiseTest`)
/// and run against wptserve, through `redirect.py` hops to `record-headers.py`, whose recorded
/// headers are then fetched and checked as the test asserts.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTFetchMetadataGeneratedTests {
  static let directory = "/fetch/metadata/generated/"

  @Test(arguments: ["fetch.sub.html", "fetch.https.sub.html"])
  func file(name: String) async throws {
    let server = try #require(WPTServer.current)
    let markup = try String(
      contentsOf: Fixtures.suites.appending(path: "wpt" + Self.directory + name), encoding: .utf8)
    let script = ReferrerPolicyPageMarkup(markup: markup).inlineScripts.joined(separator: "\n")
    let tests = try await FetchMetadataPromiseTest.all(in: script)
    let scheme = name.contains(".https.") ? "https" : "http"
    let page = try WPTPage(Self.directory + name, server: server, scheme: scheme)
    var outcomes: [(name: String, passed: Bool)] = []
    for test in tests {
      outcomes.append((test.name, try await Self.passes(test, page: page, server: server)))
    }
    try Ratchet(upstreamPath: "wpt" + Self.directory + name).check(outcomes)
  }

  /// Whether the request the test makes resolves and its recorded headers are as it asserts.
  static func passes(_ test: FetchMetadataPromiseTest, page: WPTPage, server: WPTServer)
    async throws -> Bool
  {
    guard test.isUnderstood else { return false }

    let key = UUID().uuidString
    let requestInit = WPTRequestInit(
      mode: test.requestInit["mode"].flatMap(RequestMode.init(rawValue:)) ?? .cors,
      credentials: test.requestInit["credentials"].flatMap(CredentialsMode.init(rawValue:))
        ?? .sameOrigin)
    let url = try FetchMetadataRequestURL(server: server).url(key: key, origins: test.origins)
    let request = try #require(page.request(url, requestInit))
    guard !(await page.fetch(request)).isNetworkError,
      let headers = try await recordedHeaders(key: key, page: page)
    else { return false }

    return test.assertions.allSatisfy { assertion in
      switch assertion {
      case .absent(let name): headers[name] == nil
      case .present(let name): headers[name] != nil
      case .values(let name, let values): headers[name] == values
      }
    }
  }

  /// What `record-headers.py` recorded under `key`, as `retrieve()` in `helper.sub.js` reads
  /// it: nil unless it answers 200 with a JSON object of header names to lists of values.
  static func recordedHeaders(key: String, page: WPTPage) async throws -> [String: [String]]? {
    let path = "/fetch/metadata/resources/record-headers.py?retrieve&key=" + key
    let response = await page.fetch(try #require(page.request(path)))
    guard response.status == 200, let body = try? await response.body?.allBytes() else {
      return nil
    }

    return (try? JSONSerialization.jsonObject(with: Data(body))) as? [String: [String]]
  }
}

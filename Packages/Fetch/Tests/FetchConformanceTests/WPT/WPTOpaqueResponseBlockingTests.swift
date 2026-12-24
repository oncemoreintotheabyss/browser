import Testing
import WPTPageFetching

@testable import Fetch

/// web-platform-tests' `fetch/orb/tentative/*.sub.any.js`, the `fetch(..., {mode: "no-cors"})`
/// subtests, ported from their scripts at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78,
/// against wptserve's static files in `fetch/orb/resources/` and its `header()`, `status()`,
/// and `slice()` pipes. The `<img>`, `<audio>`, `<video>`, and `<script>` subtests need a
/// page.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTOpaqueResponseBlockingTests {
  /// One subtest: a file in `fetch/orb/resources/`, the pipes it is served with, and whether
  /// ORB lets it through.
  struct Case: Sendable {
    var file: String
    var pipes: [String]
    var isAllowed: Bool
    var message: String

    static func allow(_ file: String, _ pipes: [String], _ message: String) -> Case {
      Case(file: file, pipes: pipes, isAllowed: true, message: message)
    }

    static func block(_ file: String, _ pipes: [String], _ message: String) -> Case {
      Case(file: file, pipes: pipes, isAllowed: false, message: message)
    }
  }

  @Test(arguments: WPTOpaqueResponseBlockingCases.files)
  func opaqueResponseBlocking(file: String) async throws {
    let server = try #require(WPTServer.current)
    let page = try WPTPage("/fetch/orb/tentative/\(file).html", server: server)
    let resources = try server.url("http", subdomain: "www1", path: "/fetch/orb/resources/")
    var outcomes: [(name: String, passed: Bool)] = []
    for testCase in try #require(WPTOpaqueResponseBlockingCases.cases[file]) {
      let pipe = testCase.pipes.isEmpty ? "" : "?pipe=" + testCase.pipes.joined(separator: "|")
      let url = resources.serialized + testCase.file + pipe
      let request = try #require(page.request(url, mode: .noCORS))
      let response = await page.fetch(request)
      outcomes.append(
        (
          "fetch(..., {mode: \"no-cors\"}): \(testCase.message)",
          response.isNetworkError != testCase.isAllowed
        ))
    }
    try Ratchet(upstreamPath: "wpt/fetch/orb/tentative/\(file).js").check(outcomes)
  }
}

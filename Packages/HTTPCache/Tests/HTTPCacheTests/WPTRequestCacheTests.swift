import ConformanceRunner
import Foundation
import Testing

/// web-platform-tests' `fetch/api/request/request-cache-*.any.js`, each test twice (an `ETag`
/// and a `Last-Modified`) through Fetch's cache modes and `PrivateCache` against wptserve's
/// `fetch/api/request/resources/cache.py`, one ratchet per file. They report in Fetch's
/// "wpt fetch" row.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTRequestCacheTests {
  static let files = (try? WPTRequestCacheFile.load()) ?? []

  @Test func theFilesAreThere() {
    #expect(Self.files.count == 7, "Tests/Fixtures/wpt-request-cache is missing files")
  }

  @Test(.timeLimit(.minutes(1)), arguments: files.map(\.name))
  func file(name: String) async throws {
    let file = try #require(Self.files.first { $0.name == name })
    let server = try #require(WPTServer.current)
    let path = file.pagePath
    let page = try server.url("http", path: path)
    let crossOriginPage = try server.url("http", subdomain: "www1", path: path)
    let network = try server.network()
    var results: [CaseResult] = []
    for test in file.tests {
      for validator in [WPTRequestCacheRun.Validator.tag, .date] {
        let run = WPTRequestCacheRun(
          test, validator: validator, page: page, crossOriginPage: crossOriginPage,
          network: network)
        let outcome = await ConformanceRows.outcome { try await run.run() }
        results.append(CaseResult(id: run.name, outcome: outcome))
      }
    }
    try ConformanceRows.checkWPTFetch("fetch/api/request/\(name)", results)
  }
}

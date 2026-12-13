import ConformanceRunner
import Foundation
import Testing

/// http-tests/cache-tests, the tests a browser's cache runs, each through Fetch and
/// `PrivateCache` against `CacheTestServer`, one ratchet per suite file.
@Suite struct CacheTestsConformanceTests {
  static let suites = (try? CacheTestsSuite.load()) ?? []

  @Test func theSuiteIsThere() {
    #expect(!Self.suites.isEmpty, "Tests/Fixtures/cache-tests/tests.json is missing or unreadable")
  }

  @Test(.timeLimit(.minutes(1)), arguments: suites.map(\.id))
  func suite(id: String) async throws {
    let suite = try #require(Self.suites.first { $0.id == id })
    var results: [CaseResult] = []
    for test in suite.tests where test.isForBrowsers {
      let outcome = await ConformanceRows.outcome { try await CacheTestRun(test).run() }
      results.append(CaseResult(id: test.id, outcome: outcome))
    }
    try ConformanceRows.checkCacheTests(id, results)
  }
}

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
    var outcomes: [(name: String, passed: Bool)] = []
    for test in suite.tests where test.isForBrowsers {
      do {
        try await CacheTestRun(test).run()
        outcomes.append((test.id, true))
      } catch {
        if ProcessInfo.processInfo.environment["HTTPCACHE_PRINT_FAILURES"] != nil {
          print("FAIL \(test.id): \(error)")
        }
        outcomes.append((test.id, false))
      }
    }
    try Ratchet(suiteID: id).check(outcomes)
  }
}

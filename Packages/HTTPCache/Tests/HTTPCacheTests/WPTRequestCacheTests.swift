import Foundation
import Testing

/// web-platform-tests' `fetch/api/request/request-cache-*.any.js`, each test twice (an `ETag`
/// and a `Last-Modified`) through Fetch's cache modes and `PrivateCache` against
/// `WPTRequestCacheServer`, one ratchet per file. They report in Fetch's "wpt fetch" row.
@Suite struct WPTRequestCacheTests {
  static let files = (try? WPTRequestCacheFile.load()) ?? []

  @Test func theFilesAreThere() {
    #expect(Self.files.count == 7, "Tests/Fixtures/wpt-request-cache is missing files")
  }

  @Test(.timeLimit(.minutes(1)), arguments: files.map(\.name))
  func file(name: String) async throws {
    let file = try #require(Self.files.first { $0.name == name })
    var outcomes: [(name: String, passed: Bool)] = []
    for test in file.tests {
      for validator in [WPTRequestCacheRun.Validator.tag, .date] {
        let run = WPTRequestCacheRun(test, validator: validator, page: file.page)
        do {
          try await run.run()
          outcomes.append((run.name, true))
        } catch {
          if ProcessInfo.processInfo.environment["HTTPCACHE_PRINT_FAILURES"] != nil {
            print("FAIL \(name): \(run.name): \(error)")
          }
          outcomes.append((run.name, false))
        }
      }
    }
    try Ratchet(name: "wpt fetch", suite: "wpt", path: "fetch/api/request/\(name)").check(outcomes)
  }
}

import Foundation
import Testing

/// web-platform-tests' `fetch/http-cache/*.any.js`, each test through Fetch and
/// `PrivateCache` against `WPTHTTPCacheServer`, one ratchet per file. They report in Fetch's
/// "wpt fetch" row.
@Suite struct WPTHTTPCacheTests {
  static let files = (try? WPTHTTPCacheFile.load()) ?? []

  @Test func theFilesAreThere() {
    #expect(Self.files.count == 12, "Tests/Fixtures/wpt-http-cache is missing files")
  }

  @Test(.timeLimit(.minutes(1)), arguments: files.map(\.name))
  func file(name: String) async throws {
    let file = try #require(Self.files.first { $0.name == name })
    var outcomes: [(name: String, passed: Bool)] = []
    for test in file.tests {
      do {
        try await WPTHTTPCacheRun(test, page: file.page).run()
        outcomes.append((test.name, true))
      } catch {
        if ProcessInfo.processInfo.environment["HTTPCACHE_PRINT_FAILURES"] != nil {
          print("FAIL \(name): \(test.name): \(error)")
        }
        outcomes.append((test.name, false))
      }
    }
    try Ratchet(name: "wpt fetch", suite: "wpt", path: "fetch/http-cache/\(name)").check(outcomes)
  }
}

import ConformanceRunner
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
    try await ConformanceRows.runWPTHTTPCache(file)
  }
}

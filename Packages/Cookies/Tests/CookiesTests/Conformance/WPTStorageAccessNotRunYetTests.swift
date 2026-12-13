import Foundation
import Testing
import WPTSubtests

/// Web-platform-tests' `storage-access-api` directory, for the Storage Access API, which decides
/// when a third-party context gets its cookies: nothing here runs it yet (it needs frames, a
/// server, and the JavaScript bindings), so every test file is reported as not run yet with its
/// subtests counted, and the "wpt storage-access-api" row measures the whole suite.
@Suite struct WPTStorageAccessNotRunYetTests {
  @Test func reportsEveryTestFile() throws {
    let files = try WPTTestDirectory(path: "storage-access-api", suiteFolder: Suite.url("wpt"))
      .testFiles()

    #expect(!files.isEmpty)
    for file in files {
      try ConformanceResult(
        name: "wpt storage-access-api",
        area: .networking,
        suite: "wpt",
        path: file.path,
        passing: 0,
        total: 0,
        upstreamTotal: try WPTNotRunYetTests.upstreamTotal(of: file.path),
        expectedFailures: 0
      ).write()
    }
  }
}

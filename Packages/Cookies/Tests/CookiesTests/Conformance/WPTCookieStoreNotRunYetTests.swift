import Foundation
import Testing
import WPTSubtests

/// Web-platform-tests' `cookiestore` directory, for the Cookie Store API: nothing here runs it
/// yet (it needs a document, a service worker, and the JavaScript bindings), so every test file is
/// reported as not run yet with its subtests counted, and the "wpt cookiestore" row measures the
/// whole suite.
@Suite struct WPTCookieStoreNotRunYetTests {
  @Test func reportsEveryTestFile() throws {
    let files = try WPTTestDirectory(path: "cookiestore", suiteFolder: Suite.url("wpt")).testFiles()

    #expect(!files.isEmpty)
    for file in files {
      try ConformanceResult(
        name: "wpt cookiestore",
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

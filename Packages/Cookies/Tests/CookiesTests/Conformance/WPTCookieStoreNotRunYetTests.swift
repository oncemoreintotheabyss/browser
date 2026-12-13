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
      try Ratchet(
        name: "wpt cookiestore", suite: "wpt", path: file.path,
        upstreamTotal: try WPTNotRunYetTests.upstreamTotal(of: file.path)
      ).check([])
    }
  }
}

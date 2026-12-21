import Foundation
import Testing
import WPTSubtests

/// Web-platform-tests' `cookiestore` directory, for the Cookie Store API: the files that run in a
/// window run in `WPTCookieStoreTests`; the rest (service worker files and pages that need frames
/// or the server's substitutions) are reported as not run yet with their subtests counted, so the
/// "wpt cookiestore" row measures the whole suite.
@Suite struct WPTCookieStoreNotRunYetTests {
  @Test func reportsEveryTestFileNotRun() throws {
    let files = try WPTTestDirectory(
      path: "cookiestore", suiteFolder: Suite.url("wpt"),
      fetchedFolders: WPTNotRunYetTests.fetchedFolders
    ).testFiles()
    let run = Set(try WPTCookieStoreTests.filesRun())

    #expect(!files.isEmpty)
    for file in files where !run.contains(file.path) {
      try Ratchet(
        name: "wpt cookiestore", suite: "wpt", path: file.path,
        upstreamTotal: try WPTNotRunYetTests.upstreamTotal(of: file.path)
      ).check([])
    }
  }
}

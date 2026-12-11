import Foundation
import Testing
import WPTSubtests

/// The rest of web-platform-tests' `cookies` directory: every test file no ratchet here runs
/// (most need a document, `document.cookie`, frames, or a server), reported as not run yet with
/// its subtests counted, so the "wpt cookies" row measures the whole suite.
@Suite struct WPTNotRunYetTests {
  static let directory = "cookies"
  static let row = "wpt cookies"

  /// The upstream test files whose cases are ported by hand and run.
  static let filesRun: Set<String> = [
    "cookies/attributes/attributes-ctl.sub.html",
    "cookies/attributes/invalid.html",
    "cookies/attributes/max-age.html",
    "cookies/attributes/path.html",
    "cookies/name/name-ctl.html",
    "cookies/name/name.html",
    "cookies/path/match.html",
    "cookies/prefix/__host.document-cookie.html",
    "cookies/prefix/__host.document-cookie.https.html",
    "cookies/prefix/__host.header.html",
    "cookies/prefix/__host.header.https.html",
    "cookies/prefix/__secure.document-cookie.html",
    "cookies/prefix/__secure.document-cookie.https.html",
    "cookies/prefix/__secure.header.html",
    "cookies/prefix/__secure.header.https.html",
    "cookies/prefix/document-cookie.non-secure.html",
    "cookies/size/name-and-value.html",
    "cookies/value/value-ctl.html",
    "cookies/value/value-overwrite.https.window.js",
    "cookies/value/value.html",
  ]

  static let suiteFolder = Suite.url("wpt")

  static func testFiles() throws -> [WPTTestFile] {
    try WPTTestDirectory(path: directory, suiteFolder: suiteFolder).testFiles()
  }

  /// The subtests upstream has in a file, counted by running it in JavaScriptCore. A file the
  /// counter finds no subtest in still holds one test; a count that is only a lower bound
  /// still keeps the row from being complete.
  static func upstreamTotal(of path: String) throws -> Int {
    let count = try WPTSubtestCounter().count(WPTTestFile(path: path, suiteFolder: suiteFolder))
    return max(1, count.count)
  }

  /// Every file run is a test file upstream lists.
  @Test func everyFileRunIsUpstream() throws {
    let upstream = Set(try Self.testFiles().map(\.path))

    #expect(Self.filesRun.subtracting(upstream).sorted() == [])
  }

  @Test func reportsEveryFileNotRunYet() throws {
    let paths = try Self.testFiles().map(\.path).filter { !Self.filesRun.contains($0) }

    #expect(!paths.isEmpty)
    for path in paths {
      try ConformanceResult(
        name: Self.row,
        area: .networking,
        suite: "wpt",
        path: path,
        passing: 0,
        total: 0,
        upstreamTotal: try Self.upstreamTotal(of: path),
        expectedFailures: 0
      ).write()
    }
  }
}

import ConformanceRunner
import Foundation
import Testing
import WPTSubtests

/// The rest of web-platform-tests' `encoding` directory: every test file no
/// ratchet here runs, reported as not run yet with its subtests counted, so
/// the "wpt encoding" row measures the whole suite.
@Suite struct WPTNotRunYetTests {
  /// The folders `script/bootstrap` fetches: scripts are read only from these, so that the
  /// counts do not depend on what other packages fetched into the shared cache.
  static let fetchedFolders = ["common", "encoding", "interfaces", "resources"]

  static let directory = WPTTestDirectory(
    path: "encoding",
    suiteFolder: Fixtures.packageRoot.appending(path: "Suites/wpt", directoryHint: .isDirectory),
    fetchedFolders: fetchedFolders
  )

  /// Files about decoding a document, which DocumentLoader ports and reports in its own
  /// "wpt encoding" row; left out here so the area counts each file once.
  static let filesDocumentLoaderRuns: Set<String> = [
    "encoding/bom-handling.html",
    "encoding/remove-only-one-bom.html",
    "encoding/sniffing.html",
    "encoding/utf-32-from-win1252.html",
    "encoding/utf-32.html",
  ]

  @Test func everyFileRunIsATestFile() throws {
    let paths = Set(try Self.directory.testFiles().map(\.path))

    #expect(WPTFilesRun.paths.subtracting(paths).isEmpty)
    #expect(Self.filesDocumentLoaderRuns.subtracting(paths).isEmpty)
  }

  /// What the files that run whole elsewhere would need here, by path.
  static let missing: [String: SkipReason] = [
    "encoding/eof-shift_jis.html": .needsFeature("reftests"),
    "encoding/eof-utf-8-one.html": .needsFeature("reftests"),
    "encoding/eof-utf-8-three.html": .needsFeature("reftests"),
    "encoding/eof-utf-8-two.html": .needsFeature("reftests"),
    "encoding/json-document-utf8.html": .needsFeature("wptserve's Python handlers"),
    "encoding/single-byte-decoder-iframe.window.js": .needsFeature("wptserve's Python handlers"),
    "encoding/streams/realms.window.js": .needsFeature("element.style"),
  ]

  /// Each subtest is a skip: these files need their scripts run, or what `missing` names. A
  /// file the counter finds no subtest in still holds one test (`WPTSubtestCases` names it by
  /// its path).
  @Test func reportsEveryOtherTestFile() async throws {
    let filesRun = WPTFilesRun.paths.union(Self.filesDocumentLoaderRuns)
    for file in try Self.directory.testFiles() where !filesRun.contains(file.path) {
      let ratchet = Ratchet(row: ConformanceRatchet.row(file.path))
      let reason = Self.missing[file.path] ?? .needsScripting
      try await ratchet.run(WPTSubtestCases(file: file)) { _ in .skip(reason) }
    }
  }
}

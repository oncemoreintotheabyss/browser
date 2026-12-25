import ConformanceRunner
import Foundation
import Testing
import WPTSubtests

/// web-platform-tests' CSS Syntax and CSS Parser API directories, none of which runs yet: most
/// of their files parse through the CSSOM, which needs a page and its scripts. Each directory is
/// reported whole as not run yet in one record, so that its row measures the whole suite.
@Suite struct WPTNotRunYetTests {
  /// Each directory with the browser-specs shortname of the spec it measures.
  static let directories = [
    "css/css-parser-api": "css-parser-api",
    "css/css-syntax": "css-syntax-3",
  ]

  /// The folders `script/bootstrap` fetches: scripts are read only from these, so that the
  /// counts do not depend on what other packages fetched into the shared cache.
  static let fetchedFolders = [
    "common", "css/css-parser-api", "css/css-syntax", "css/support", "interfaces", "resources",
  ]

  static let suiteFolder = TokenizerCorpus.packageFolder.appending(path: "Suites/wpt")

  @Test(arguments: directories.keys.sorted())
  func reportsTheDirectoryNotRunYet(path: String) async throws {
    let directory = WPTTestDirectory(
      path: path, suiteFolder: Self.suiteFolder, fetchedFolders: Self.fetchedFolders)
    let name = String(path.dropFirst("css/".count))
    let row = ReportRow(
      name: "wpt \(name)", area: .css, suite: "wpt", path: path, spec: Self.directories[path])
    try await Ratchet(row: row).run(WPTDirectoryCases(directory: directory)) { _ in
      .skip(.other("not run yet: most parse through the CSSOM, which needs a page"))
    }
  }
}

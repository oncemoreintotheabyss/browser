import ConformanceRunner
import Testing
import WPTSubtests

/// The text and font modules' web-platform-tests directories, none of which runs yet (the few
/// cases ported by hand are this package's own tests), each reported whole as not run yet in
/// one record, so that each module's row measures its whole directory. Most are reftests,
/// which need the whole rendering pipeline.
@Suite struct WPTNotRunYetTests {
  /// Each directory with its report row's name and the browser-specs shortname of the spec it
  /// measures: the current level of the spec's series.
  static let directories: [String: (name: String, spec: String)] = [
    "css/WOFF2": ("wpt WOFF2", "WOFF2"),
    "css/css-fonts": ("wpt css-fonts", "css-fonts-4"),
    "css/css-size-adjust": ("wpt css-size-adjust", "css-size-adjust-1"),
    "css/css-text": ("wpt css-text", "css-text-3"),
  ]

  /// The folders `script/bootstrap` fetches: scripts are read only from these, so that the
  /// counts do not depend on what other packages fetched into the shared cache.
  static let fetchedFolders = [
    "common", "css/WOFF2", "css/css-fonts", "css/css-size-adjust", "css/css-text", "css/support",
    "resources",
  ]

  /// The folders of property files Style runs and reports in its rows of the same names.
  static let styleFolders = [
    "css/css-fonts/parsing/",
    "css/css-size-adjust/parsing/",
    "css/css-text/parsing/",
  ]

  @Test(arguments: directories.keys.sorted())
  func reportsTheDirectoryNotRunYet(path: String) async throws {
    let row = try #require(Self.directories[path])
    let directory = WPTTestDirectory(
      path: path, suiteFolder: PackageFolders(containing: #filePath).suites.appending(path: "wpt"),
      fetchedFolders: Self.fetchedFolders)
    let styleFiles = try directory.testFiles().map(\.path).filter { file in
      Self.styleFolders.contains { file.hasPrefix($0) }
    }
    let report = ReportRow(name: row.name, area: .css, suite: "wpt", path: path, spec: row.spec)
    let notRun = WPTDirectoryCases(directory: directory, excluding: Set(styleFiles))
    try await Ratchet(row: report).run(notRun) { _ in
      .skip(.other("not run yet: most are reftests, which need rendering"))
    }
  }
}

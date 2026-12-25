import ConformanceRunner
import Testing
import WPTSubtests

/// The CSS box, flow, and fragmentation modules' web-platform-tests directories, none of which
/// runs yet, each reported whole as not run yet in one record, so that each module's row
/// measures its whole directory. Most are reftests, which RenderPage's ratchet will run.
///
/// Not here: the `parsing` folders Style reports (`styleFolders`);
/// `css/css-contain`, which Style's "wpt css-contain" row reports whole;
/// `css/css-flexbox`, which `FlexboxConformanceTests` and `WPTNotRunYetTests` report; and
/// `css/css-grid` (#878); and `css/css-zoom`, whose one test is a crash test, which WPTSubtests
/// does not count yet (#2935).
@Suite struct WPTModulesNotRunYetTests {
  /// Each directory with the browser-specs shortname of the spec it measures: the current
  /// level of the spec's series.
  static let directories = [
    "css/css-align": "css-align-3",
    "css/css-box": "css-box-3",
    "css/css-break": "css-break-3",
    "css/css-content": "css-content-3",
    "css/css-display": "css-display-3",
    "css/css-gaps": "css-gaps-1",
    "css/css-inline": "css-inline-3",
    "css/css-lists": "css-lists-3",
    "css/css-logical": "css-logical-1",
    "css/css-multicol": "css-multicol-1",
    "css/css-overflow": "css-overflow-3",
    "css/css-position": "css-position-3",
    "css/css-pseudo": "css-pseudo-4",
    "css/css-sizing": "css-sizing-3",
    "css/css-tables": "css-tables-3",
    "css/css-viewport": "css-viewport-1",
    "css/css-writing-modes": "css-writing-modes-4",
  ]

  /// The folders of property files Style runs and reports in its rows of the same names.
  static let styleFolders = [
    "css/css-align/parsing/",
    "css/css-box/parsing/",
    "css/css-display/parsing/",
    "css/css-overflow/parsing/",
    "css/css-position/parsing/",
    "css/css-sizing/parsing/",
  ]

  @Test(arguments: directories.keys.sorted())
  func reportsTheDirectoryNotRunYet(path: String) async throws {
    let directory = WPTTestDirectory(
      path: path, suiteFolder: FlexboxConformanceTests.ratchet.suiteRoot,
      fetchedFolders: CheckLayoutRatchet.fetchedFolders)
    let styleFiles = try directory.testFiles().map(\.path).filter { file in
      Self.styleFolders.contains { file.hasPrefix($0) }
    }
    let name = String(path.dropFirst("css/".count))
    let row = ReportRow(
      name: "wpt \(name)", area: .css, suite: "wpt", path: path, spec: Self.directories[path])
    let cases = WPTDirectoryCases(directory: directory, excluding: Set(styleFiles))
    try await Ratchet(row: row).run(cases) { _ in
      .skip(.other("not run yet: most are reftests, which need rendering"))
    }
  }
}

import ConformanceRunner
import Testing
import WPTSubtests

/// The CSS box, flow, fragmentation, paged media, anchor positioning, shapes, and ruby modules'
/// web-platform-tests directories, none of which
/// runs yet, each reported whole as not run yet in one record, so that each module's row
/// measures its whole directory. Most are reftests, which RenderPage's ratchet will run.
///
/// Not here: the `parsing` folders Style reports (`styleFolders`);
/// `css/css-contain`, which Style's "wpt css-contain" row reports whole;
/// `css/css-flexbox`, which `FlexboxConformanceTests` and `WPTNotRunYetTests` report; and
/// `css/css-grid`, which `GridConformanceTests` and `GridNotRunYetTests` report; and
/// `css/css-zoom`, whose one test is a crash test, which WPTSubtests does not count yet (#2935);
/// and `css/css-gcpm` and `css/css-round-display`, whose files are all manual tests, which
/// web-platform-tests' manifest does not count.
@Suite struct WPTModulesNotRunYetTests {
  /// Each directory with the browser-specs shortname of the spec it measures: the current
  /// level of the spec's series.
  /// `css/printing` tests printing across several specs, so it names none.
  static let directories: [String: String?] = [
    "css/css-align": "css-align-3",
    "css/css-anchor-position": "css-anchor-position-1",
    "css/css-box": "css-box-3",
    "css/css-break": "css-break-3",
    "css/css-content": "css-content-3",
    "css/css-display": "css-display-3",
    "css/css-exclusions": "css-exclusions-1",
    "css/css-gaps": "css-gaps-1",
    "css/css-inline": "css-inline-3",
    "css/css-lists": "css-lists-3",
    "css/css-logical": "css-logical-1",
    "css/css-multicol": "css-multicol-1",
    "css/css-overflow": "css-overflow-3",
    "css/css-page": "css-page-3",
    "css/css-position": "css-position-3",
    "css/css-pseudo": "css-pseudo-4",
    "css/css-rhythm": "css-rhythm-1",
    "css/css-ruby": "css-ruby-1",
    "css/css-shapes": "css-shapes-1",
    "css/css-sizing": "css-sizing-3",
    "css/css-tables": "css-tables-3",
    "css/css-viewport": "css-viewport-1",
    "css/css-writing-modes": "css-writing-modes-4",
    "css/printing": nil,
  ]

  /// The folders of property files Style runs and reports in its rows of the same names.
  static let styleFolders = [
    "css/css-align/parsing/",
    "css/css-box/parsing/",
    "css/css-content/parsing/",
    "css/css-display/parsing/",
    "css/css-inline/parsing/",
    "css/css-lists/parsing/",
    "css/css-logical/parsing/",
    "css/css-overflow/parsing/",
    "css/css-position/parsing/",
    "css/css-sizing/parsing/",
    "css/css-writing-modes/parsing/",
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
    let spec = Self.directories[path] ?? nil
    let row = ReportRow(name: "wpt \(name)", area: .css, suite: "wpt", path: path, spec: spec)
    let cases = WPTDirectoryCases(directory: directory, excluding: Set(styleFiles))
    try await Ratchet(row: row).run(cases) { _ in
      .skip(.other("not run yet: most are reftests, which need rendering"))
    }
  }
}

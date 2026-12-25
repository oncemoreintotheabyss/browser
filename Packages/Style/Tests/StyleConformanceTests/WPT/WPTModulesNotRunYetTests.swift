import ConformanceRunner
import Testing
import WPTSubtests

/// The web-platform-tests directories of the modules beside the cascade whose work is parsing,
/// cascading, and computing values (custom properties, conditional rules, media queries,
/// nesting, and the rest), none of which runs yet, each reported whole as not run yet in one
/// record, so that each module's row measures its whole directory. Most of their files are
/// reftests or check the CSSOM.
@Suite struct WPTModulesNotRunYetTests {
  /// Each directory with the browser-specs shortname of the spec it measures: the current
  /// level of the spec's series. `css/css-forced-color-adjust` tests a property of CSS Color
  /// Adjustment.
  static let directories = [
    "css/css-color-adjust": "css-color-adjust-1",
    "css/css-color-hdr": "css-color-hdr-1",
    "css/css-conditional": "css-conditional-5",
    "css/css-env": "css-env-1",
    "css/css-forced-color-adjust": "css-color-adjust-1",
    "css/css-mixins": "css-mixins-1",
    "css/css-namespaces": "css-namespaces-3",
    "css/css-nesting": "css-nesting-1",
    "css/css-properties-values-api": "css-properties-values-api-1",
    "css/css-style-attr": "css-style-attr",
    "css/mediaqueries": "mediaqueries-5",
  ]

  @Test(arguments: directories.keys.sorted())
  func reportsTheDirectoryNotRunYet(path: String) async throws {
    let directory = WPTTestDirectory(
      path: path, suiteFolder: ConformanceRatchet.suite,
      fetchedFolders: ConformanceRatchet.fetchedFolders)
    let name = String(path.dropFirst("css/".count))
    let row = ReportRow(
      name: "wpt \(name)", area: .css, suite: "wpt", path: path, spec: Self.directories[path])
    // `css/css-color-adjust/parsing` is the row `WPTRow.colorAdjustParsing`.
    let reported = try WPTRow.colorAdjustParsing.testFiles()
    try await Ratchet(row: row, folders: ConformanceRatchet.folders).run(
      WPTDirectoryCases(directory: directory, excluding: reported)
    ) { _ in
      .skip(.other("not run yet: most are reftests, which need rendering, or check the CSSOM"))
    }
  }
}

import ConformanceRunner
import Testing
import WPTSubtests

/// The rest of each web-platform-tests directory the package reports: every test file the
/// reftest ratchet does not run (the reftests outside its folders, and testharness.js files,
/// which need scripts), reported as not run yet, one record per directory, so that the rows
/// measure the whole directory.
@Suite struct WPTNotRunYetTests {
  /// The directories reported whole, each with its report row's name and the browser-specs
  /// shortname of the spec it measures (the current level of its series), if browser-specs
  /// has one. The CSS painting modules' rows are RenderPage's because their tests are
  /// reftests, which its ratchet will run.
  static let directories: [String: (name: String, spec: String?)] = [
    "css/CSS2": ("wpt CSS2", "CSS2"),
    "css/compositing": ("wpt compositing", "compositing-2"),
    "css/css-backgrounds": ("wpt css-backgrounds", "css-backgrounds-3"),
    "css/css-borders": ("wpt css-borders", "css-borders-4"),
    "css/css-image-animation": ("wpt css-image-animation", "css-image-animation-1"),
    "css/css-images": ("wpt css-images", "css-images-3"),
    "css/css-masking": ("wpt css-masking", "css-masking-1"),
    "css/css-painting": ("wpt css-painting", nil),
    "css/css-shadow": ("wpt css-shadow", "css-shadow-1"),
    "css/css-text-decor": ("wpt css-text-decor", "css-text-decor-3"),
    "css/css-ui": ("wpt css-ui", "css-ui-4"),
    "css/css-will-change": ("wpt css-will-change", "css-will-change-1"),
    "css/fill-stroke": ("wpt fill-stroke", "fill-stroke-3"),
    "css/filter-effects": ("wpt filter-effects", "filter-effects-1"),
  ]

  /// The folders of property files Style runs and reports in its rows of the same names.
  static let styleFolders = [
    "css/css-backgrounds/parsing/",
    "css/css-borders/parsing/",
    "css/css-images/parsing/",
    "css/css-text-decor/parsing/",
    "css/css-ui/parsing/",
    "css/css-will-change/parsing/",
    "css/filter-effects/parsing/",
  ]

  @Test func findsTheTestFiles() throws {
    let cases = try WPTDirectoryCases(directory: directory("css/CSS2")).cases()

    #expect(cases.count > 8_000, "run script/bootstrap to fetch web-platform-tests")
  }

  @Test(arguments: directories.keys.sorted())
  func reportsTheTestsNotRunYet(directory path: String) async throws {
    let reported = try #require(Self.directories[path])
    let row = ReportRow(
      name: reported.name, area: .css, suite: "wpt", path: path, spec: reported.spec)
    let styleFiles = try directory(path).testFiles().map(\.path).filter { file in
      Self.styleFolders.contains { file.hasPrefix($0) }
    }
    let notRun = WPTDirectoryCases(
      directory: directory(path), excluding: try Self.reftestsRun().union(styleFiles))
    try await Ratchet(row: row).run(notRun) { _ in
      .skip(.other("not run yet: a reftest outside the folders the ratchet runs, or scripted"))
    }
  }

  private func directory(_ path: String) -> WPTTestDirectory {
    WPTTestDirectory(
      path: path, suiteFolder: ReftestConformanceTests.suiteRoot,
      fetchedFolders: ReftestConformanceTests.fetchedFolders)
  }

  /// The reftests the ratchet reports, run or skipped, by their paths from the checkout's root.
  static func reftestsRun() throws -> Set<String> {
    Set(try ReftestConformanceTests.folders.flatMap(ReftestConformanceTests.reftests).map(\.path))
  }
}

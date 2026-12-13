import Foundation
import WPTSubtests

/// A row of the conformance report for web-platform-tests: a directory of
/// the pinned checkout, which the row measures whole, and the files of it
/// that a ratchet here runs. Every other test file of the directory is
/// reported as not run yet by `WPTNotRunYetTests`, with its subtests
/// counted, so the row's upstream total is the directory's.
struct WPTRow: Sendable {
  var name: String
  var directory: String
  /// When the row measures only part of the directory, the start of the
  /// names of the files it measures.
  var fileNamePrefix = ""
  /// When the row measures only some files of the directory, their paths from the root of
  /// the checkout.
  var onlyPaths: Set<String>?
  /// The paths, from the root of the checkout, of the files whose results
  /// the row's ratchet writes, run or not.
  var filesReported: @Sendable () throws -> Set<String>

  static let cascade = WPTRow(name: "wpt css-cascade", directory: CascadeLayerTests.folder) {
    Set(CascadeLayerTests.files.map { "\(CascadeLayerTests.folder)/\($0)" })
  }

  static let color = WPTRow(name: "wpt css-color", directory: "css/css-color") {
    Set(ColorParsingTests.files.map { "\(ColorParsingTests.folder)/\($0)" })
  }

  /// Style's share of `css/selectors`: the rest of it is `Selectors`' row,
  /// which leaves this directory out. A few `css3-modsel-*.xml` files are
  /// not tests to web-platform-tests (no reference and no script), so
  /// neither the ratchet's count nor this row has them.
  static let contain = WPTRow(name: "wpt css-contain", directory: "css/css-contain") {
    Set(ContainParsingTests.files.map { "\(ContainParsingTests.folder)/\($0)" })
  }

  static let selectors = WPTRow(name: "wpt css/selectors", directory: CSS3SelectorsTests.folder) {
    let folder = CSS3SelectorsTests.folder
    let directory = WPTTestDirectory(path: folder, suiteFolder: ConformanceRatchet.suite)
    let testFiles = Set(try directory.testFiles().map(\.path))
    return testFiles.intersection(try CSS3SelectorsTests.files().map { "\(folder)/\($0)" })
  }

  /// The `:lang()` files of `css/selectors/i18n`, which add up with
  /// `selectors` to one row. The rest of `i18n` is `Selectors`' row.
  static let selectorsLang = WPTRow(
    name: "wpt css/selectors",
    directory: SelectorsLangTests.folder,
    fileNamePrefix: SelectorsLangTests.fileNamePrefix
  ) {
    Set(try SelectorsLangTests.files().map { "\(SelectorsLangTests.folder)/\($0)" })
  }

  /// The `css/selectors` pages `SelectorsPageTests` runs, which add up with `selectors` to
  /// one row. `Selectors` leaves them out of its row.
  static let selectorsPages = WPTRow(
    name: "wpt css/selectors",
    directory: "css/selectors",
    onlyPaths: Set(SelectorsPageTests.files)
  ) {
    Set(SelectorsPageTests.files)
  }

  static let values = WPTRow(name: "wpt css-values", directory: MathFunctionTests.folder) {
    Set(MathFunctionTests.files.map { "\(MathFunctionTests.folder)/\($0)" })
  }

  static let all: [WPTRow] = [
    cascade,
    color,
    contain,
    selectors,
    selectorsLang,
    selectorsPages,
    values,
  ]

  /// The test files of the directory the row measures, as
  /// web-platform-tests' manifest finds them.
  func testFiles() throws -> Set<String> {
    let testDirectory = WPTTestDirectory(path: directory, suiteFolder: ConformanceRatchet.suite)
    let start = "\(directory)/\(fileNamePrefix)"
    let paths = Set(try testDirectory.testFiles().map(\.path).filter { $0.hasPrefix(start) })
    guard let onlyPaths else { return paths }
    return paths.intersection(onlyPaths)
  }

  /// Writes a result for each file a ratchet ran, by its cases, with the
  /// file's subtests as counted by `WPTSubtestCounter` as its upstream
  /// total when there are more of them than cases run.
  func report(_ results: [String: [(name: String, failed: Bool)]]) throws {
    for (path, cases) in results {
      let passing = cases.count { !$0.failed }
      try write(
        path: path,
        passing: passing,
        total: cases.count,
        expectedFailures: ConformanceRatchet.expectedFailureCount(path))
    }
  }

  /// Writes the result of a test file not run yet.
  func reportNotRun(_ path: String) throws {
    try write(path: path, passing: 0, total: 0, expectedFailures: 0)
  }

  /// A file the counter finds no subtest in still holds one test, as a
  /// reftest does.
  private func write(path: String, passing: Int, total: Int, expectedFailures: Int) throws {
    let file = WPTTestFile(path: path, suiteFolder: ConformanceRatchet.suite)
    let counted = try WPTSubtestCounter().count(file).count
    try ConformanceResult(
      name: name,
      area: .css,
      suite: "wpt",
      path: path,
      passing: passing,
      total: total,
      upstreamTotal: max(1, total, counted),
      expectedFailures: expectedFailures
    ).write()
  }
}

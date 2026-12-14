import ConformanceRunner
import Foundation
import Testing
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

  /// Checks and reports each file a ratchet ran against its list,
  /// `Tests/ExpectedFailures/wpt/<path>.txt`. The cases keep the names the
  /// port gave them, padded with skips up to the file's subtests as
  /// `WPTSubtestCounter` counts them (`WPTPortedFile.padded`).
  func check(
    _ results: [String: [(name: String, failed: Bool)]],
    sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    for (path, cases) in results.sorted(by: { $0.key < $1.key }) {
      let file = WPTTestFile(path: path, suiteFolder: ConformanceRatchet.suite)
      let ported = ConformanceRatchet.numbered(cases).map {
        ConformanceRatchet.result(name: $0.name, failed: $0.failed)
      }
      let padded = try WPTPortedFile(file: file).padded(
        ported, notPorted: .other("not ported"))
      try ratchet(path).check(padded, sourceLocation: sourceLocation)
    }
  }

  /// Reports a test file not run yet: each subtest the counter finds is
  /// skipped, and a file it finds none in still holds one test, as a
  /// reftest does.
  func reportNotRun(_ path: String) async throws {
    let file = WPTTestFile(path: path, suiteFolder: ConformanceRatchet.suite)
    try await ratchet(path).run(WPTSubtestCases(file: file)) { _ in
      .skip(.other("not ported: most need rendering or the CSSOM"))
    }
  }

  private func ratchet(_ path: String) -> Ratchet {
    Ratchet(
      row: ReportRow(name: name, area: .css, suite: "wpt", path: path),
      folders: ConformanceRatchet.folders)
  }
}

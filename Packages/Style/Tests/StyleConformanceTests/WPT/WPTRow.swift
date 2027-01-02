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
  /// The browser-specs shortname of the spec the row measures: for a CSS
  /// directory, the current level of its series as browser-specs gives it.
  var spec: String
  /// When the row measures only part of the directory, the start of the
  /// names of the files it measures.
  var fileNamePrefix = ""
  /// When the row measures only some files of the directory, their paths from the root of
  /// the checkout.
  var onlyPaths: Set<String>?
  /// The paths, from the root of the checkout, of the files whose results
  /// the row's ratchet writes, run or not.
  var filesReported: @Sendable () throws -> Set<String>

  static let cascade = WPTRow(
    name: "wpt css-cascade", directory: CascadeLayerTests.folder, spec: "css-cascade-4"
  ) {
    Set(CascadeLayerTests.files.map { "\(CascadeLayerTests.folder)/\($0)" })
      .union(ComputedStylePageTests.files(in: CascadeLayerTests.folder))
  }

  static let color = WPTRow(name: "wpt css-color", directory: "css/css-color", spec: "css-color-4")
  {
    Set(ColorParsingTests.files.map { "\(ColorParsingTests.folder)/\($0)" })
      .union(ComputedStylePageTests.files(in: "css/css-color"))
  }

  /// Style's share of `css/selectors`: the rest of it is `Selectors`' row,
  /// which leaves this directory out. A few `css3-modsel-*.xml` files are
  /// not tests to web-platform-tests (no reference and no script), so
  /// neither the ratchet's count nor this row has them.
  static let contain = WPTRow(
    name: "wpt css-contain", directory: "css/css-contain", spec: "css-contain-2"
  ) {
    Set(ContainParsingTests.files.map { "\(ContainParsingTests.folder)/\($0)" })
      .union(ComputedStylePageTests.files(in: "css/css-contain"))
  }

  /// The property files of `css/css-display`, which check what Style parses and computes.
  /// The rest of the directory is `Layout`'s row of the same name, which leaves this folder out.
  static let displayParsing = WPTRow(
    name: "wpt css-display", directory: "css/css-display/parsing", spec: "css-display-3"
  ) {
    ComputedStylePageTests.files(in: "css/css-display/parsing")
  }

  /// The property files of `css/css-flexbox`, which check what Style parses and computes.
  /// The rest of the directory is `Layout`'s row of the same name, which leaves this folder out.
  static let flexboxParsing = WPTRow(
    name: "wpt css-flexbox", directory: "css/css-flexbox/parsing", spec: "css-flexbox-1"
  ) {
    ComputedStylePageTests.files(in: "css/css-flexbox/parsing")
  }

  /// The property files of `css/css-align`, which check what Style parses and computes.
  /// The rest of the directory is `Layout`'s row of the same name, which leaves this folder out.
  static let alignParsing = WPTRow(
    name: "wpt css-align", directory: "css/css-align/parsing", spec: "css-align-3"
  ) {
    ComputedStylePageTests.files(in: "css/css-align/parsing")
  }

  /// The property files of `css/css-backgrounds`, which check what Style parses and computes.
  /// The rest of the directory is `RenderPage`'s row of the same name, which leaves this folder
  /// out.
  static let backgroundsParsing = WPTRow(
    name: "wpt css-backgrounds", directory: "css/css-backgrounds/parsing",
    spec: "css-backgrounds-3"
  ) {
    ComputedStylePageTests.files(in: "css/css-backgrounds/parsing")
  }

  /// The property files of `css/css-box`, which check what Style parses and computes.
  /// The rest of the directory is `Layout`'s row of the same name, which leaves this folder out.
  static let boxParsing = WPTRow(
    name: "wpt css-box", directory: "css/css-box/parsing", spec: "css-box-3"
  ) {
    ComputedStylePageTests.files(in: "css/css-box/parsing")
  }

  /// The property files of `css/css-sizing`, which check what Style parses and computes.
  /// The rest of the directory is `Layout`'s row of the same name, which leaves this folder out.
  static let sizingParsing = WPTRow(
    name: "wpt css-sizing", directory: "css/css-sizing/parsing", spec: "css-sizing-3"
  ) {
    ComputedStylePageTests.files(in: "css/css-sizing/parsing")
  }

  /// The one parsing file of `css/css-sizing/stretch`, which adds up with `sizingParsing` to
  /// one row. `Layout`'s row of the same name leaves it out and has the rest of the folder.
  static let sizingStretchParsing = WPTRow(
    name: "wpt css-sizing", directory: "css/css-sizing/stretch", spec: "css-sizing-3",
    onlyPaths: ["css/css-sizing/stretch/parsing.html"]
  ) {
    ComputedStylePageTests.files(in: "css/css-sizing/stretch")
  }

  /// The property files of `css/css-fonts`, which check what Style parses and computes.
  /// The rest of the directory is `Typesetting`'s row of the same name, which leaves this
  /// folder out.
  static let fontsParsing = WPTRow(
    name: "wpt css-fonts", directory: "css/css-fonts/parsing", spec: "css-fonts-4"
  ) {
    ComputedStylePageTests.files(in: "css/css-fonts/parsing")
  }

  /// The property files of `css/css-inline`, which check what Style parses and computes.
  /// The rest of the directory is `Layout`'s row of the same name, which leaves this folder out.
  static let inlineParsing = WPTRow(
    name: "wpt css-inline", directory: "css/css-inline/parsing", spec: "css-inline-3"
  ) {
    ComputedStylePageTests.files(in: "css/css-inline/parsing")
  }

  /// The property files of `css/css-lists`, which check what Style parses and computes.
  /// The rest of the directory is `Layout`'s row of the same name, which leaves this folder out.
  static let listsParsing = WPTRow(
    name: "wpt css-lists", directory: "css/css-lists/parsing", spec: "css-lists-3"
  ) {
    ComputedStylePageTests.files(in: "css/css-lists/parsing")
  }

  /// The property files of `css/css-text`, which check what Style parses and computes.
  /// The rest of the directory is `Typesetting`'s row of the same name, which leaves this
  /// folder out.
  static let textParsing = WPTRow(
    name: "wpt css-text", directory: "css/css-text/parsing", spec: "css-text-3"
  ) {
    ComputedStylePageTests.files(in: "css/css-text/parsing")
  }

  /// The property files of `css/css-ui`, which check what Style parses and computes.
  /// The rest of the directory is `RenderPage`'s row of the same name, which leaves this folder
  /// out.
  static let uiParsing = WPTRow(
    name: "wpt css-ui", directory: "css/css-ui/parsing", spec: "css-ui-4"
  ) {
    ComputedStylePageTests.files(in: "css/css-ui/parsing")
  }

  /// The property files of `css/css-logical`, which check what Style parses and computes.
  /// The rest of the directory is `Layout`'s row of the same name, which leaves this folder out.
  static let logicalParsing = WPTRow(
    name: "wpt css-logical", directory: "css/css-logical/parsing", spec: "css-logical-1"
  ) {
    ComputedStylePageTests.files(in: "css/css-logical/parsing")
  }

  /// The property files of `css/css-overflow`, which check what Style parses and computes.
  /// The rest of the directory is `Layout`'s row of the same name, which leaves this folder out.
  static let overflowParsing = WPTRow(
    name: "wpt css-overflow", directory: "css/css-overflow/parsing", spec: "css-overflow-3"
  ) {
    ComputedStylePageTests.files(in: "css/css-overflow/parsing")
  }

  /// The property files of `css/css-position`, which check what Style parses and computes.
  /// The rest of the directory is `Layout`'s row of the same name, which leaves this folder out.
  static let positionParsing = WPTRow(
    name: "wpt css-position", directory: "css/css-position/parsing", spec: "css-position-3"
  ) {
    ComputedStylePageTests.files(in: "css/css-position/parsing")
  }

  /// The property files of `css/css-tables`, which check what Style parses and computes.
  /// The rest of the directory is `Layout`'s row of the same name, which leaves this folder out.
  static let tablesParsing = WPTRow(
    name: "wpt css-tables", directory: "css/css-tables/parsing", spec: "css-tables-3"
  ) {
    ComputedStylePageTests.files(in: "css/css-tables/parsing")
  }

  static let selectors = WPTRow(
    name: "wpt css/selectors", directory: CSS3SelectorsTests.folder, spec: "selectors-4"
  ) {
    let folder = CSS3SelectorsTests.folder
    let directory = WPTTestDirectory(
      path: folder, suiteFolder: ConformanceRatchet.suite,
      fetchedFolders: ConformanceRatchet.fetchedFolders)
    let testFiles = Set(try directory.testFiles().map(\.path))
    return testFiles.intersection(try CSS3SelectorsTests.files().map { "\(folder)/\($0)" })
  }

  /// The `:lang()` files of `css/selectors/i18n`, which add up with
  /// `selectors` to one row. The rest of `i18n` is `Selectors`' row.
  static let selectorsLang = WPTRow(
    name: "wpt css/selectors",
    directory: SelectorsLangTests.folder,
    spec: "selectors-4",
    fileNamePrefix: SelectorsLangTests.fileNamePrefix
  ) {
    Set(try SelectorsLangTests.files().map { "\(SelectorsLangTests.folder)/\($0)" })
  }

  /// The `css/selectors` pages `SelectorsPageTests` runs, which add up with `selectors` to
  /// one row. `Selectors` leaves them out of its row.
  static let selectorsPages = WPTRow(
    name: "wpt css/selectors",
    directory: "css/selectors",
    spec: "selectors-4",
    onlyPaths: Set(SelectorsPageTests.files)
  ) {
    Set(SelectorsPageTests.files)
  }

  /// `css/selectors/invalidation`, which `InvalidationPageTests` runs and which adds up with
  /// `selectors` to one row. `Selectors` leaves the folder out of its row.
  static let selectorsInvalidation = WPTRow(
    name: "wpt css/selectors",
    directory: InvalidationPageTests.folder,
    spec: "selectors-4"
  ) {
    Set(InvalidationPageTests.files)
  }

  static let values = WPTRow(
    name: "wpt css-values", directory: MathFunctionTests.folder, spec: "css-values-4"
  ) {
    Set(MathFunctionTests.files.map { "\(MathFunctionTests.folder)/\($0)" })
      .union(ComputedStylePageTests.files(in: MathFunctionTests.folder))
  }

  /// `css/css-variables`, whose testharness files `ComputedStylePageTests` runs.
  static let variables = WPTRow(
    name: "wpt css-variables", directory: "css/css-variables", spec: "css-variables-1"
  ) {
    ComputedStylePageTests.files(in: "css/css-variables")
  }

  static let all: [WPTRow] = [
    alignParsing,
    backgroundsParsing,
    bordersParsing,
    boxParsing,
    cascade,
    color,
    colorAdjustParsing,
    contain,
    contentParsing,
    displayParsing,
    filterEffectsParsing,
    flexboxParsing,
    fontsParsing,
    gridParsing,
    imagesParsing,
    inlineParsing,
    listsParsing,
    logicalParsing,
    overflowParsing,
    pageParsing,
    positionParsing,
    selectors,
    selectorsInvalidation,
    selectorsLang,
    selectorsPages,
    sizeAdjustParsing,
    sizingParsing,
    sizingStretchParsing,
    tablesParsing,
    textDecorParsing,
    textParsing,
    uiParsing,
    values,
    variables,
    viewportParsing,
    willChangeParsing,
    writingModesParsing,
  ]

  /// The test files of the directory the row measures, as
  /// web-platform-tests' manifest finds them.
  func testFiles() throws -> Set<String> {
    let testDirectory = WPTTestDirectory(
      path: directory, suiteFolder: ConformanceRatchet.suite,
      fetchedFolders: ConformanceRatchet.fetchedFolders)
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
      let file = WPTTestFile(
        path: path, suiteFolder: ConformanceRatchet.suite,
        fetchedFolders: ConformanceRatchet.fetchedFolders)
      let ported = ConformanceRatchet.numbered(cases).map {
        ConformanceRatchet.result(name: $0.name, failed: $0.failed)
      }
      let padded = try WPTPortedFile(file: file).padded(
        ported, notPorted: .other("not ported"))
      let ratchet = ratchet(path)
      let errata = try WPTPageErrata(of: ratchet.row)
      let corrected = errata.applied(to: padded, sourceLocation: sourceLocation)
      try ratchet.check(corrected, errata: errata.count, sourceLocation: sourceLocation)
    }
  }

  /// Reports a test file not run yet: each subtest the counter finds is
  /// skipped, and a file it finds none in still holds one test, as a
  /// reftest does.
  func reportNotRun(_ path: String) async throws {
    let file = WPTTestFile(
      path: path, suiteFolder: ConformanceRatchet.suite,
      fetchedFolders: ConformanceRatchet.fetchedFolders)
    try await ratchet(path).run(WPTSubtestCases(file: file)) { _ in
      .skip(.other("not ported: most need rendering or the CSSOM"))
    }
  }

  private func ratchet(_ path: String) -> Ratchet {
    Ratchet(
      row: ReportRow(name: name, area: .css, suite: "wpt", path: path, spec: spec),
      folders: ConformanceRatchet.folders)
  }
}

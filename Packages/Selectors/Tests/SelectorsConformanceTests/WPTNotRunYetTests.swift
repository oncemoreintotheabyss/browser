import ConformanceRunner
import Testing
import WPTSubtests

/// The rest of web-platform-tests' `css/selectors` directory: every test file
/// no ratchet here runs (most are reftests, which need rendering, or check
/// the DOM's `querySelector` and `matches`), reported as not run yet with its
/// subtests counted, so the "wpt css/selectors" row measures the whole suite.
@Suite struct WPTNotRunYetTests {
  /// The upstream files the ratchet runs, each whole; it checks that every
  /// file it is given is listed here.
  static let filesRun: Set<String> = [
    "css/selectors/attribute-selector-escape.html",
    "css/selectors/attribute-selectors/attribute-case/cssom.html",
    "css/selectors/attribute-selectors/attribute-case/semantics.html",
    "css/selectors/attribute-selectors/attribute-case/syntax.html",
    "css/selectors/child-indexed-during-parse.html",
    "css/selectors/child-indexed-pseudo-class.html",
    "css/selectors/class-prefix-selector-has-matching.tentative.html",
    "css/selectors/class-prefix-selector-matching-quirks.tentative.html",
    "css/selectors/class-prefix-selector-matching.tentative.html",
    "css/selectors/class-prefix-selector-queryselector.tentative.html",
    "css/selectors/dir-pseudo-on-bdi-element.html",
    "css/selectors/dir-selector-auto.html",
    "css/selectors/dir-selector-querySelector.html",
    "css/selectors/first-child.html",
    "css/selectors/first-of-type.html",
    "css/selectors/has-argument-with-explicit-scope.html",
    "css/selectors/heading-prefixed.html",
    "css/selectors/heading.html",
    "css/selectors/has-basic.html",
    "css/selectors/has-matches-to-uninserted-elements.html",
    "css/selectors/has-relative-argument.html",
    "css/selectors/i18n/lang-pseudo-class-disconnected.html",
    "css/selectors/is-where-basic.html",
    "css/selectors/is-where-not.html",
    "css/selectors/last-child.html",
    "css/selectors/last-of-type.html",
    "css/selectors/missing-right-token.html",
    "css/selectors/not-complex.html",
    "css/selectors/only-child.html",
    "css/selectors/only-of-type.html",
    "css/selectors/parsing/invalid-pseudos.html",
    "css/selectors/parsing/parse-anplusb.html",
    "css/selectors/parsing/parse-attribute.html",
    "css/selectors/parsing/parse-child.html",
    "css/selectors/parsing/parse-class-prefix.tentative.html",
    "css/selectors/parsing/parse-class.html",
    "css/selectors/parsing/parse-descendant.html",
    "css/selectors/parsing/parse-focus-visible.html",
    "css/selectors/parsing/parse-has-class-prefix.tentative.html",
    "css/selectors/parsing/parse-has-disallow-nesting-has-inside-has.html",
    "css/selectors/parsing/parse-has-forgiving-selector.html",
    "css/selectors/parsing/parse-has-slotted.tentative.html",
    "css/selectors/parsing/parse-has.html",
    "css/selectors/parsing/parse-heading.html",
    "css/selectors/parsing/parse-id.html",
    "css/selectors/parsing/parse-is-where.html",
    "css/selectors/parsing/parse-is.html",
    "css/selectors/parsing/parse-not.html",
    "css/selectors/parsing/parse-part.html",
    "css/selectors/parsing/parse-sibling.html",
    "css/selectors/parsing/parse-slotted.html",
    "css/selectors/parsing/parse-state.html",
    "css/selectors/parsing/parse-universal.html",
    "css/selectors/parsing/parse-where.html",
    "css/selectors/pseudo-enabled-disabled.html",
    "css/selectors/query/query-is.html",
    "css/selectors/query/query-where.html",
    "css/selectors/selector-after-font-family.html",
    "css/selectors/selector-placeholder-shown-emptify-placeholder.html",
    "css/selectors/selectors-4/lang-singleton-subtag-matching.html",
  ]

  /// The folders, and the files by the start of their path, that Style
  /// runs through the cascade and reports in its own "wpt css/selectors"
  /// row, run or not, so this row leaves them out. The single files are
  /// Style's `SelectorsPageTests`, which read computed style.
  static let foldersStyleReports = [
    "css/selectors/attribute-selectors/attribute-case/xhtml-mixed-case-attribute-ancestor.xhtml",
    "css/selectors/class-selector-escape-exclamation.html",
    "css/selectors/forgiving-selector-list-comma-in-block.html",
    "css/selectors/has-specificity.html",
    "css/selectors/has-where-computed.html",
    "css/selectors/hash-collision.html",
    "css/selectors/i18n/css3-selectors-lang-",
    "css/selectors/i18n/lang-pseudo-class-empty-attribute.xhtml",
    "css/selectors/invalidation/",
    "css/selectors/is-nested.html",
    "css/selectors/is-specificity.html",
    "css/selectors/is-where-error-recovery.html",
    "css/selectors/is-where-pseudo-classes.html",
    "css/selectors/not-specificity.html",
    "css/selectors/nth-last-child-invalid.html",
    "css/selectors/old-tests/",
    "css/selectors/placeholder-shown.html",
    "css/selectors/selectors-attr-many-2.html",
    "css/selectors/x-pseudo-element.html",
  ]

  static let directory = WPTTestDirectory(
    path: "css/selectors", suiteFolder: ConformanceRatchet.suite,
    fetchedFolders: ConformanceRatchet.fetchedFolders)

  /// The test files not run, one argument each, so that they are counted in
  /// parallel: counting runs each file in JavaScriptCore.
  static let filesNotRun: [String] = {
    let files = (try? directory.testFiles()) ?? []
    return files.map(\.path).filter { path in
      !filesRun.contains(path) && !foldersStyleReports.contains { path.hasPrefix($0) }
    }
  }()

  @Test func leavesOutTheFilesStyleReports() {
    #expect(!Self.filesNotRun.contains { $0.hasPrefix("css/selectors/old-tests/") })
  }

  @Test func leavesOutTheLangFilesStyleReports() {
    let langFiles = Self.filesNotRun.filter {
      $0.hasPrefix("css/selectors/i18n/css3-selectors-lang-")
    }

    #expect(langFiles == [])
    #expect(Self.filesNotRun.contains { $0.hasPrefix("css/selectors/i18n/") })
  }

  @Test func everyFileRunIsATestFile() throws {
    let paths = Set(try Self.directory.testFiles().map(\.path))

    #expect(!Self.filesNotRun.isEmpty)
    #expect(Self.filesRun.subtracting(paths).isEmpty)
  }

  @Test(arguments: filesNotRun)
  func reportsAFileNotRunYet(path: String) async throws {
    let file = WPTTestFile(
      path: path, suiteFolder: ConformanceRatchet.suite,
      fetchedFolders: ConformanceRatchet.fetchedFolders)
    try await Ratchet(row: ConformanceRatchet.row(path)).run(WPTSubtestCases(file: file)) { _ in
      .skip(.other("not ported: reftests, and pages that change or need host state"))
    }
  }
}

import Testing
import WPTSubtests

/// The rest of web-platform-tests' `url` directory: every test file whose
/// subtests no data-driven ratchet here runs, reported as not run yet with
/// its subtests counted, so the "wpt url" row measures the whole suite.
@Suite struct WPTNotRunYetTests {
  /// The test files whose subtests the ratchets here run, ported or through
  /// the data file they read: `url-constructor.any.js` reads
  /// `urltestdata.json` and `urltestdata-javascript-only.json`, and so on.
  static let runThroughTheirData: Set<String> = [
    "url/IdnaTestV2-removed.any.js",
    "url/IdnaTestV2.any.js",
    "url/failure.html",
    "url/percent-encoding.window.js",
    "url/toascii.window.js",
    "url/url-constructor.any.js",
    "url/url-origin.any.js",
    "url/url-setters-lone-surrogates.any.js",
    "url/url-setters-stripping.any.js",
    "url/url-setters.any.js",
    "url/url-statics-canparse.any.js",
    "url/url-tojson.any.js",
  ]

  /// The test files `URLPageTests` runs whole in JavaScriptCore.
  static let runWhole = Set(URLPageTests.files.map { "url/" + $0 })

  /// The test files FormEncoding runs and reports, with their whole subtest
  /// counts, as `wpt url URLSearchParams`: counting them here too would
  /// count them twice.
  static let reportedByFormEncoding: Set<String> = [
    "url/urlencoded-parser.any.js",
    "url/urlsearchparams-append.any.js",
    "url/urlsearchparams-constructor.any.js",
    "url/urlsearchparams-delete.any.js",
    "url/urlsearchparams-foreach.any.js",
    "url/urlsearchparams-get.any.js",
    "url/urlsearchparams-getall.any.js",
    "url/urlsearchparams-has.any.js",
    "url/urlsearchparams-set.any.js",
    "url/urlsearchparams-size.any.js",
    "url/urlsearchparams-sort.any.js",
    "url/urlsearchparams-stringifier.any.js",
  ]

  /// The test files HTMLElements runs through `<a>` and `<area>` and
  /// reports as `wpt url a and area`. Its `<a>` and `<area>` subtests of
  /// `toascii.window.js` are reported there too.
  static let reportedByHTMLElements: Set<String> = [
    "url/a-element-origin-xhtml.xhtml",
    "url/a-element-origin.html",
    "url/a-element-xhtml.xhtml",
    "url/a-element.html",
    "url/url-setters-a-area.window.js",
  ]

  /// The test files Fetch runs and reports in the "wpt url" row: they fetch from wptserve,
  /// which this package's tests cannot reach, since Fetch depends on WebURL.
  static let reportedByFetch: Set<String> = [
    "url/idlharness.any.js"
  ]

  /// The folders `script/bootstrap` fetches: scripts are read only from these, so that the
  /// counts do not depend on what other packages fetched into the shared cache.
  static let fetchedFolders = ["common", "interfaces", "resources", "url"]

  static let directory = WPTTestDirectory(
    path: "url",
    suiteFolder: ConformanceSuite.packageDirectory.appending(
      path: "Suites/wpt", directoryHint: .isDirectory),
    fetchedFolders: fetchedFolders
  )

  @Test func everyFileRunThroughItsDataIsATestFile() throws {
    let paths = Set(try Self.directory.testFiles().map(\.path))

    #expect(Self.runThroughTheirData.isSubset(of: paths))
    #expect(Self.runWhole.isSubset(of: paths))
    #expect(Self.reportedByFormEncoding.isSubset(of: paths))
    #expect(Self.reportedByHTMLElements.isSubset(of: paths))
    #expect(Self.reportedByFetch.isSubset(of: paths))
  }

  @Test func reportsEveryOtherTestFile() throws {
    let counter = WPTSubtestCounter()
    let reportedElsewhere = Self.runThroughTheirData
      .union(Self.runWhole)
      .union(Self.reportedByFormEncoding)
      .union(Self.reportedByHTMLElements)
      .union(Self.reportedByFetch)
    for file in try Self.directory.testFiles() where !reportedElsewhere.contains(file.path) {
      // A file the counter finds no subtest in still holds one test; a
      // count that is only a lower bound still keeps the row from being
      // complete.
      let count = max(1, try counter.count(file).count)
      try ConformanceRatchet(upstreamFile: String(file.path.dropFirst("url/".count)))
        .verify([], upstreamTotal: count)
    }
  }
}

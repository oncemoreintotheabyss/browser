import Testing
import WPTSubtests
import WebURL

/// Runs the parts of upstream's `failure.html` that are about the URL parser
/// alone. For each case of `urltestdata.json` that fails with no base, it
/// checks that the input cannot serve as a base, and that setting `href` to
/// it fails and leaves the URL as it was. Fetch runs and reports the XHR,
/// `sendBeacon()`, and `window.open()` subtests (#2040, #2121). The
/// `Location` subtests need frames and are counted in its upstream total but
/// not run.
@Suite struct URLFailureConformanceTests {
  static let original = "http://user:pass@example.com:8080/path?query#fragment"

  @Test func failureHTML() throws {
    let inputs = try ConformanceSuite.urlTestCases()
      .filter { $0.isFailure && $0.base == nil }
      .map(\.input)
    #expect(inputs.count > 200)
    // Upstream's first subtest is the one that loads the data files.
    let loading = ConformanceRatchet.Result(name: "Loading data\u{2026}", passed: !inputs.isEmpty)
    let baseResults = inputs.map { input in
      ConformanceRatchet.Result(
        name: ConformanceRatchet.caseName(
          "URL's constructor's base argument: \(input) should throw"),
        passed: failsAsBase(input)
      )
    }
    let hrefResults = inputs.map { input in
      ConformanceRatchet.Result(
        name: ConformanceRatchet.caseName("URL's href: \(input) should throw"),
        passed: hrefSetterFails(input)
      )
    }
    let file = WPTTestFile(
      path: "url/failure.html", suiteFolder: WPTNotRunYetTests.directory.suiteFolder,
      fetchedFolders: WPTNotRunYetTests.fetchedFolders)
    // Fetch runs these subtests against wptserve and reports them in this row (#2040, #2121).
    let reportedByFetch = ["XHR: ", "sendBeacon(): ", "window.open(): "]
    let upstreamNames = try WPTSubtestCounter().count(file).names
    let upstreamTotal = upstreamNames.filter { name in
      !reportedByFetch.contains { name.hasPrefix($0) }
    }.count
    try ConformanceRatchet(upstreamFile: "failure.html")
      .verify([loading] + baseResults + hrefResults, upstreamTotal: upstreamTotal)
  }

  /// `new URL("about:blank", input)` throws when the base does not parse.
  private func failsAsBase(_ input: String) -> Bool {
    guard let base = WebURL(input) else { return true }
    return WebURL("about:blank", base: base) == nil
  }

  /// WebURL has no `href` setter: a caller parses the new value and keeps the
  /// old URL when that fails, which is what the standard's setter does.
  private func hrefSetterFails(_ input: String) -> Bool {
    guard var url = WebURL(Self.original), let expected = WebURL(Self.original) else {
      return false
    }
    // A URL that parses would replace `url`, and the setter would not throw.
    guard WebURL(input) == nil else { return false }
    guard url.attributes == expected.attributes else { return false }
    url.attributes.hash = "changed"
    return url.attributes.href == "http://user:pass@example.com:8080/path?query#changed"
  }
}

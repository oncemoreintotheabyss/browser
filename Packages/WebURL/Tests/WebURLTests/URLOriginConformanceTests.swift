import Testing
import WebURL

/// Runs upstream's `url-origin.any.js`: every case of `urltestdata.json` and
/// `urltestdata-javascript-only.json` that gives an origin, parsed against its
/// base, with the URL's origin compared to it.
@Suite struct URLOriginConformanceTests {
  @Test func urlOriginAnyJS() throws {
    let cases =
      try ConformanceSuite.urlTestCases()
      + ConformanceSuite.urlTestCases(named: "urltestdata-javascript-only.json")
    // Upstream's first subtest is the one that loads the two files.
    let loading = ConformanceRatchet.Result(name: "Loading data…", passed: !cases.isEmpty)
    let origins = cases.compactMap { testCase -> ConformanceRatchet.Result? in
      guard let expectedOrigin = testCase.expected["origin"] else { return nil }
      return ConformanceRatchet.Result(
        name: ConformanceRatchet.caseName(testCase.input, testCase.base ?? "(no base)"),
        passed: origin(of: testCase) == expectedOrigin
      )
    }
    let results = [loading] + origins
    #expect(results.count > 400)
    try ConformanceRatchet(upstreamFile: "url-origin.any.js").verify(results)
  }

  private func origin(of testCase: URLTestCase) -> String? {
    guard let base = testCase.base else { return WebURL(testCase.input)?.attributes.origin }
    guard let baseURL = WebURL(base) else { return nil }
    return WebURL(testCase.input, base: baseURL)?.attributes.origin
  }
}

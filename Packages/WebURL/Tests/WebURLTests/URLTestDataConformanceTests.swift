import Testing
import WebURL

/// Runs `urltestdata.json` the way upstream's `url-constructor.any.js` does:
/// parse the input against the base, then compare every attribute.
@Suite struct URLTestDataConformanceTests {
  /// The attributes upstream compares, in its order.
  private let attributeNames = [
    "href", "protocol", "username", "password", "host", "hostname", "port", "pathname", "search",
    "hash",
  ]

  @Test func urlTestDataJSON() throws {
    let cases = try ConformanceSuite.urlTestCases()
    #expect(cases.count > 800)
    try ConformanceRatchet(upstreamFile: "urltestdata.json").verify(results(of: cases))
  }

  /// The cases upstream keeps apart because they hold lone surrogates, which
  /// only a language with non-scalar-value strings can pass in. Here each
  /// lone surrogate arrives as U+FFFD, as it does from JavaScript.
  @Test func urlTestDataJavaScriptOnlyJSON() throws {
    let name = "urltestdata-javascript-only.json"
    let cases = try ConformanceSuite.urlTestCases(named: name)
    #expect(!cases.isEmpty)
    try ConformanceRatchet(upstreamFile: name).verify(results(of: cases))
  }

  private func results(of cases: [URLTestCase]) -> [ConformanceRatchet.Result] {
    cases.map { testCase in
      ConformanceRatchet.Result(
        name: ConformanceRatchet.caseName(testCase.input, testCase.base ?? "(no base)"),
        passed: passes(testCase)
      )
    }
  }

  private func passes(_ testCase: URLTestCase) -> Bool {
    let url = parse(testCase)
    if testCase.isFailure {
      return url == nil
    }
    guard let url else { return false }
    let actual = attributes(of: url)
    guard attributeNames.allSatisfy({ actual[$0] == testCase.expected[$0] }) else { return false }
    // Upstream's `url-origin.any.js`: the origin is only given for some cases.
    guard let expectedOrigin = testCase.expected["origin"] else { return true }
    return url.attributes.origin == expectedOrigin
  }

  private func parse(_ testCase: URLTestCase) -> WebURL? {
    guard let base = testCase.base else { return WebURL(testCase.input) }
    guard let baseURL = WebURL(base) else { return nil }
    return WebURL(testCase.input, base: baseURL)
  }

  private func attributes(of url: WebURL) -> [String: String] {
    let attributes = url.attributes
    return [
      "hash": attributes.hash,
      "host": attributes.host,
      "hostname": attributes.hostname,
      "href": attributes.href,
      "password": attributes.password,
      "pathname": attributes.pathname,
      "port": attributes.port,
      "protocol": attributes.protocol,
      "search": attributes.search,
      "username": attributes.username,
    ]
  }
}

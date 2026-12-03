import Testing
import WebURL

/// Runs the upstream IDNA files. Each case is a domain and its expected ASCII
/// form; upstream checks it by putting the domain into a URL.
@Suite struct DomainConformanceTests {
  /// `toascii.window.js`: the URL constructor, then the `host` and `hostname`
  /// setters. Its `<a>` and `<area>` variants need a DOM and are not run.
  @Test func toASCIIJSON() throws {
    let cases = try ConformanceSuite.domainTestCases(named: "toascii.json")
    var results: [ConformanceRatchet.Result] = []
    for testCase in cases {
      results.append(result(of: testCase, variant: "URL", passed: passesInURL(testCase)))
      results.append(
        result(of: testCase, variant: "host setter", passed: passesInSetter(testCase, \.host)))
      results.append(
        result(
          of: testCase, variant: "hostname setter", passed: passesInSetter(testCase, \.hostname)))
    }

    #expect(results.count > 200)
    try ConformanceRatchet(upstreamFile: "toascii.json").verify(results)
  }

  /// `IdnaTestV2.any.js`, which skips the empty input because it cannot be
  /// tested through a URL.
  @Test func idnaTestV2JSON() throws {
    let cases = try ConformanceSuite.domainTestCases(named: "IdnaTestV2.json")
    let results = cases.filter { !$0.input.isEmpty }.map { testCase in
      result(of: testCase, variant: "URL", passed: passesInURL(testCase))
    }

    #expect(results.count > 2000)
    try ConformanceRatchet(upstreamFile: "IdnaTestV2.json").verify(results)
  }

  /// `IdnaTestV2-removed.any.js`.
  @Test func idnaTestV2RemovedJSON() throws {
    let cases = try ConformanceSuite.domainTestCases(named: "IdnaTestV2-removed.json")
    let results = cases.map { testCase in
      result(of: testCase, variant: "URL", passed: passesInURL(testCase))
    }

    #expect(!results.isEmpty)
    try ConformanceRatchet(upstreamFile: "IdnaTestV2-removed.json").verify(results)
  }

  private func result(
    of testCase: DomainTestCase,
    variant: String,
    passed: Bool
  ) -> ConformanceRatchet.Result {
    let name = ConformanceRatchet.caseName(testCase.input, variant)
    return ConformanceRatchet.Result(name: name, passed: passed)
  }

  private func passesInURL(_ testCase: DomainTestCase) -> Bool {
    let url = WebURL("https://\(testCase.input)/x")
    guard let output = testCase.output else { return url == nil }
    guard let attributes = url?.attributes else { return false }
    return attributes.host == output && attributes.hostname == output
      && attributes.pathname == "/x" && attributes.href == "https://\(output)/x"
  }

  private func passesInSetter(
    _ testCase: DomainTestCase,
    _ attribute: WritableKeyPath<WebURL.Attributes, String>
  ) -> Bool {
    guard var url = WebURL("https://x/x") else { return false }
    url.attributes[keyPath: attribute] = testCase.input
    return url.attributes[keyPath: attribute] == testCase.output ?? "x"
  }
}

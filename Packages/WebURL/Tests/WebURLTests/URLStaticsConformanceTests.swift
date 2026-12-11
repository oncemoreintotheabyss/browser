import Testing
import WebURL

/// Runs upstream's `url-statics-canparse.any.js` and
/// `url-statics-parse.any.js`. `URL.canParse(url, base)` and
/// `URL.parse(url, base)` succeed exactly when `WebURL(_:base:)` does, after
/// parsing the base. An `undefined` URL reaches the parser as the string
/// "undefined", as WebIDL converts it; an `undefined` base means none.
@Suite struct URLStaticsConformanceTests {
  /// One entry of the files' shared table.
  struct Case {
    var url: String
    var base: String?
    var expected: Bool

    var name: String { "(\(url), \(base ?? "undefined"))" }
  }

  static let canParseCases = [
    Case(url: "undefined", base: nil, expected: false),
    Case(url: "aaa:b", base: nil, expected: true),
    Case(url: "undefined", base: "aaa:b", expected: false),
    Case(url: "undefined", base: "https://test:test/", expected: false),
    Case(url: "aaa:/b", base: nil, expected: true),
    Case(url: "undefined", base: "aaa:/b", expected: true),
    Case(url: "https://test:test", base: nil, expected: false),
    Case(url: "a", base: "https://b/", expected: true),
  ]

  /// The same table without its fourth entry.
  static let parseCases = canParseCases.filter { $0.base != "https://test:test/" }

  @Test func urlStaticsCanParseAnyJS() throws {
    let results = Self.canParseCases.map { testCase in
      ConformanceRatchet.Result(
        name: "URL.canParse\(testCase.name)",
        passed: (parse(testCase) != nil) == testCase.expected
      )
    }
    #expect(results.count == 8)
    try ConformanceRatchet(upstreamFile: "url-statics-canparse.any.js").verify(results)
  }

  @Test func urlStaticsParseAnyJS() throws {
    let results = Self.parseCases.map { testCase in
      ConformanceRatchet.Result(
        name: "URL.parse\(testCase.name)",
        passed: (parse(testCase) != nil) == testCase.expected
      )
    }
    #expect(results.count == 7)
    // Upstream's last subtest checks that two calls return two JavaScript
    // objects, which is about the binding.
    try ConformanceRatchet(upstreamFile: "url-statics-parse.any.js")
      .verify(results, upstreamTotal: results.count + 1)
  }

  private func parse(_ testCase: Case) -> WebURL? {
    guard let base = testCase.base else { return WebURL(testCase.url) }
    guard let baseURL = WebURL(base) else { return nil }
    return WebURL(testCase.url, base: baseURL)
  }
}

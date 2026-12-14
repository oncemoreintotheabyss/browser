import ConformanceRunner
import Foundation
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

  @Test func urlTestDataJSON() async throws {
    let results = try await run("urltestdata.json")
    #expect(results.count > 800)
  }

  /// The cases upstream keeps apart because they hold lone surrogates, which
  /// only a language with non-scalar-value strings can pass in. Here each
  /// lone surrogate arrives as U+FFFD, as it does from JavaScript.
  @Test func urlTestDataJavaScriptOnlyJSON() async throws {
    let results = try await run("urltestdata-javascript-only.json")
    #expect(!results.isEmpty)
  }

  private func run(_ file: String) async throws -> [CaseResult] {
    let ratchet = Ratchet(
      row: ReportRow(
        name: "wpt url", area: .url, suite: "wpt", path: "url/resources/\(file)", spec: "url"))
    let adapter = JSONDataFile<URLTestCase>(
      file: ratchet.upstream,
      // Lone surrogates become U+FFFD, as they do when JavaScript hands the
      // string to `new URL()`.
      preparing: { Data(LoneSurrogateReplacer().replacingLoneSurrogates(in: Array($0))) },
      id: { CaseID.oneLine($0.input, $0.base ?? "(no base)") }
    )
    return try await ratchet.run(adapter) { outcome(of: $0.input) }
  }

  private func outcome(of testCase: URLTestCase) -> Outcome {
    let url = parse(testCase)
    if testCase.isFailure {
      return .comparing(expected: "failure", actual: url?.attributes.href ?? "failure")
    }
    guard let url else {
      return .fail(expected: testCase.expected["href"] ?? "a URL", actual: "failure")
    }
    var actual = attributes(of: url)
    actual["origin"] = url.attributes.origin
    // Upstream's `url-origin.any.js`: the origin is only given for some cases.
    let names = attributeNames + (testCase.expected["origin"] == nil ? [] : ["origin"])
    return .comparing(
      expected: listing(names, of: testCase.expected), actual: listing(names, of: actual))
  }

  private func listing(_ names: [String], of values: [String: String]) -> String {
    names.map { "\($0): \(values[$0] ?? "(none)")" }.joined(separator: ", ")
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

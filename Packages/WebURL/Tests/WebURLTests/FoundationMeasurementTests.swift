import Foundation
import Testing

/// Measures how far Foundation's `URL` and `URLComponents` are from the
/// WHATWG URL Standard, using `urltestdata.json`. The numbers are recorded in
/// `AGENT.md`; this test only prints them, because they change with the
/// operating system's Foundation, not with this package.
@Suite struct FoundationMeasurementTests {
  @Test func measureFoundationURL() throws {
    let cases = try ConformanceSuite.urlTestCases()
    #expect(cases.count > 800)

    let report = FoundationMeasurement.measure(cases: cases, name: "Foundation.URL") { testCase in
      FoundationMeasurement.foundationURL(for: testCase)
    }
    print(report)
  }

  @Test func measureFoundationURLComponents() throws {
    let cases = try ConformanceSuite.urlTestCases()
    #expect(cases.count > 800)

    let name = "Foundation.URLComponents"
    let report = FoundationMeasurement.measure(cases: cases, name: name) { testCase in
      FoundationMeasurement.foundationURLComponents(for: testCase)
    }
    print(report)
  }
}

enum FoundationMeasurement {
  /// What Foundation produced for one case, in WHATWG terms.
  struct Outcome {
    var href: String
    var components: [String: String]
  }

  static func foundationURL(for testCase: URLTestCase) -> Outcome? {
    guard let url = resolvedURL(for: testCase) else { return nil }
    return outcome(url: url, components: URLComponents(url: url, resolvingAgainstBaseURL: true))
  }

  static func foundationURLComponents(for testCase: URLTestCase) -> Outcome? {
    guard let parsed = URLComponents(string: testCase.input) else { return nil }
    guard let base = testCase.base else {
      // The WHATWG parser fails on a relative reference without a base.
      guard parsed.scheme != nil, let url = parsed.url else { return nil }
      return outcome(url: url, components: parsed)
    }
    guard let baseURL = URL(string: base), let url = parsed.url(relativeTo: baseURL) else {
      return nil
    }
    return outcome(url: url, components: URLComponents(url: url, resolvingAgainstBaseURL: true))
  }

  private static func resolvedURL(for testCase: URLTestCase) -> URL? {
    guard let base = testCase.base else {
      guard let url = URL(string: testCase.input), url.scheme != nil else { return nil }
      return url
    }
    guard let baseURL = URL(string: base) else { return nil }
    return URL(string: testCase.input, relativeTo: baseURL)
  }

  private static func outcome(url: URL, components: URLComponents?) -> Outcome {
    var fields: [String: String] = [:]
    fields["protocol"] = (components?.scheme ?? "") + ":"
    fields["username"] = components?.percentEncodedUser ?? ""
    fields["password"] = components?.percentEncodedPassword ?? ""
    fields["hostname"] = components?.percentEncodedHost ?? ""
    fields["port"] = components?.port.map(String.init) ?? ""
    fields["pathname"] = components?.percentEncodedPath ?? ""
    fields["search"] = prefixed("?", components?.percentEncodedQuery)
    fields["hash"] = prefixed("#", components?.percentEncodedFragment)
    return Outcome(href: url.absoluteString, components: fields)
  }

  /// The WHATWG `search` and `hash` getters return the empty string for an
  /// empty or missing component, and the delimiter plus the value otherwise.
  private static func prefixed(_ delimiter: String, _ value: String?) -> String {
    guard let value, !value.isEmpty else { return "" }
    return delimiter + value
  }

  /// The components compared, in the order used to name a mismatch.
  private static let componentNames = [
    "protocol", "username", "password", "hostname", "port", "pathname", "search", "hash",
  ]

  typealias Parse = (URLTestCase) -> Outcome?

  static func measure(cases: [URLTestCase], name: String, parse: Parse) -> String {
    var matches = 0
    var categories: [String: Int] = [:]

    for testCase in cases {
      let outcome = parse(testCase)
      if testCase.isFailure {
        if outcome == nil {
          matches += 1
        } else {
          categories["accepts input the standard rejects", default: 0] += 1
        }
        continue
      }
      guard let outcome else {
        categories["rejects input the standard accepts", default: 0] += 1
        continue
      }
      if outcome.href == testCase.expected["href"] {
        matches += 1
        continue
      }
      let differing = componentNames.first { outcome.components[$0] != testCase.expected[$0] }
      categories[
        "first differing component: \(differing ?? "none (serialization only)")", default: 0] += 1
    }

    var lines = ["\(name): \(matches) of \(cases.count) cases match"]
    for (category, count) in categories.sorted(by: { ($1.value, $0.key) < ($0.value, $1.key) }) {
      lines.append("  \(count)  \(category)")
    }
    return lines.joined(separator: "\n")
  }
}

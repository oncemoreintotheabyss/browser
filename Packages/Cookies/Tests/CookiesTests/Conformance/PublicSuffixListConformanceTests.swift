import Cookies
import Foundation
import Testing
import WebURL

/// The Public Suffix List's own tests, `tests/tests.txt`: a domain and its registrable domain
/// per line, `null` for none.
struct PublicSuffixListConformanceTests {
  @Test func registrableDomains() throws {
    let text = try String(
      contentsOf: Suite.url("publicsuffix-list/tests/tests.txt"), encoding: .utf8)
    let outcomes = text.split(whereSeparator: \.isNewline).compactMap { line -> Outcome? in
      guard !line.hasPrefix("//") else { return nil }

      let fields = line.split(separator: " ").map(String.init)
      guard fields.count == 2 else { return nil }

      let actual = registrableDomain(of: fields[0])
      let expected = fields[1] == "null" ? nil : host(fields[1])
      return Outcome(name: Suite.escaped(String(line)), passed: actual == expected)
    }

    try Ratchet(name: "publicsuffix-list", suite: "publicsuffix-list", path: "tests/tests.txt")
      .check(outcomes)
  }

  /// The test's input is a domain name as a user might type it. The list works on hosts, so
  /// the input becomes a URL's host first; `null` and a leading dot, which no host has, have
  /// no registrable domain.
  private func registrableDomain(of input: String) -> String? {
    guard input != "null", !input.hasPrefix("."), let domain = host(input) else { return nil }

    return PublicSuffixList.bundled.registrableDomain(of: domain)
  }

  private func host(_ input: String) -> String? {
    guard case .domain(let domain) = WebURL("http://\(input)/")?.host else { return nil }

    return domain
  }
}

import Testing
import WebURL

/// Runs `setters_tests.json` the way upstream's `url-setters.any.js` does:
/// parse `href`, set one attribute to `new_value`, then compare the
/// attributes listed under `expected`.
@Suite struct SettersConformanceTests {
  @Test func settersTestsJSON() throws {
    let groups = try ConformanceSuite.json(named: "setters_tests.json") as? [String: Any] ?? [:]
    var results: [ConformanceRatchet.Result] = []

    for (attribute, value) in groups.sorted(by: { $0.key < $1.key }) {
      guard let testCases = value as? [[String: Any]] else { continue }
      for testCase in testCases {
        guard let href = testCase["href"] as? String,
          let newValue = testCase["new_value"] as? String,
          let expected = testCase["expected"] as? [String: String]
        else { continue }

        let name = ConformanceRatchet.caseName(attribute, href, newValue)
        let passed = passes(
          href: href, attribute: attribute, newValue: newValue, expected: expected)
        results.append(ConformanceRatchet.Result(name: name, passed: passed))
      }
    }

    #expect(results.count > 250)
    try ConformanceRatchet(upstreamFile: "setters_tests.json").verify(results)
  }

  private func passes(
    href: String,
    attribute: String,
    newValue: String,
    expected: [String: String]
  ) -> Bool {
    guard var url = WebURL(href) else { return false }
    guard set(attribute, to: newValue, on: &url) else { return false }
    let actual = attributes(of: url)
    return expected.allSatisfy { actual[$0.key] == $0.value }
  }

  /// Sets one attribute by its name in the `URL` interface. Returns false
  /// for a name this suite does not know.
  private func set(_ attribute: String, to newValue: String, on url: inout WebURL) -> Bool {
    if attribute == "href" {
      // The href setter parses a new URL and throws when that fails.
      guard let parsed = WebURL(newValue) else { return false }
      url = parsed
      return true
    }
    guard let keyPath = settableAttributes[attribute] else { return false }
    url.attributes[keyPath: keyPath] = newValue
    return true
  }

  private var settableAttributes: [String: WritableKeyPath<WebURL.Attributes, String>] {
    [
      "hash": \.hash,
      "host": \.host,
      "hostname": \.hostname,
      "password": \.password,
      "pathname": \.pathname,
      "port": \.port,
      "protocol": \.protocol,
      "search": \.search,
      "username": \.username,
    ]
  }

  private func attributes(of url: WebURL) -> [String: String] {
    let attributes = url.attributes
    return [
      "hash": attributes.hash,
      "host": attributes.host,
      "hostname": attributes.hostname,
      "href": attributes.href,
      "origin": attributes.origin,
      "password": attributes.password,
      "pathname": attributes.pathname,
      "port": attributes.port,
      "protocol": attributes.protocol,
      "search": attributes.search,
      "username": attributes.username,
    ]
  }
}

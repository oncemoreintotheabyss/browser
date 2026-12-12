import Testing

/// `url/url-setters-a-area.window.js`: each case of `setters_tests.json` run
/// through an `<a>` and an `<area>`.
@Suite struct SettersConformanceTests {
  @Test func settersOnAAndArea() throws {
    let file = try URLDataFiles.json(named: "setters_tests.json") as? [String: Any] ?? [:]
    var results = [ConformanceRatchet.Result(name: "Loading data\u{2026}", passed: true)]
    for property in file.keys.sorted() where property != "comment" {
      for testCase in file[property] as? [[String: Any]] ?? [] {
        for localName in ["a", "area"] {
          results.append(try Self.run(testCase, setting: property, on: localName))
        }
      }
    }
    try ConformanceRatchet(upstreamFile: "url-setters-a-area.window.js").verify(results)
  }

  static func run(
    _ testCase: [String: Any],
    setting property: String,
    on localName: String
  ) throws -> ConformanceRatchet.Result {
    let href = testCase["href"] as? String ?? ""
    let newValue = testCase["new_value"] as? String ?? ""
    let expected = testCase["expected"] as? [String: String] ?? [:]
    var page = try TestPage(path: "url-setters-a-area.window.html")
    let link = page.link(localName, href: href)
    page.write(property, newValue, to: link)
    let passed = expected.allSatisfy { page.read($0.key, of: link) == $0.value }
    let comment = (testCase["comment"] as? String).map { " \($0)" } ?? ""
    let name = "<\(localName)>: Setting <\(href)>.\(property) = '\(newValue)'\(comment)"
    return ConformanceRatchet.Result(name: ConformanceRatchet.escaped(name), passed: passed)
  }
}

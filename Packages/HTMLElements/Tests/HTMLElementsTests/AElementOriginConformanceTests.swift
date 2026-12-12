import Testing

/// `url/a-element-origin.html` and `url/a-element-origin-xhtml.xhtml`, which
/// run `resources/a-element-origin.js`: the `origin` of an `<a>` for each case
/// of the URL data files that has one.
@Suite struct AElementOriginConformanceTests {
  @Test func aElementOrigin() throws {
    var page = try TestPage(path: "a-element-origin.html")
    let results = try Self.run(on: &page)
    try ConformanceRatchet(upstreamFile: "a-element-origin.html").verify(results)
  }

  @Test func aElementOriginXHTML() throws {
    var page = try TestPage(path: "a-element-origin-xhtml.xhtml", isXHTML: true)
    let results = try Self.run(on: &page)
    try ConformanceRatchet(upstreamFile: "a-element-origin-xhtml.xhtml").verify(results)
  }

  /// `a-element-origin.js`'s `runURLTests`, plus its "Loading data…" subtest.
  static func run(on page: inout TestPage) throws -> [ConformanceRatchet.Result] {
    var results = [ConformanceRatchet.Result(name: "Loading data\u{2026}", passed: true)]
    for fields in try URLDataFiles.urlTestCases() {
      guard let input = fields["input"] as? String, let origin = fields["origin"] as? String
      else { continue }
      let caseBase = fields["base"] as? String
      if caseBase == nil, input.hasPrefix("#") { continue }
      if let caseBase, caseBase.hasPrefix("data:") || caseBase.hasPrefix("javascript:") {
        continue
      }
      let base = caseBase ?? "about:blank"
      page.setBase(base)
      let link = page.link("a", href: input)
      let name = ConformanceRatchet.escaped("Parsing origin: <\(input)> against <\(base)>")
      let passed = link.origin(in: page.tree) == origin
      results.append(ConformanceRatchet.Result(name: name, passed: passed))
    }
    return results
  }
}

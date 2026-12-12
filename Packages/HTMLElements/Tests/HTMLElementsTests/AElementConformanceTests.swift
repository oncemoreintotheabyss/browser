import Testing

/// `url/a-element.html` and `url/a-element-xhtml.xhtml`, which run
/// `resources/a-element.js`: each case of the URL data files is parsed
/// through an `<a>` whose document has a `<base>` set to the case's base.
@Suite struct AElementConformanceTests {
  static let components = [
    "href", "protocol", "username", "password", "host", "hostname", "port", "pathname", "search",
    "hash",
  ]

  @Test func aElement() throws {
    var page = try TestPage(path: "a-element.html")
    var results = try Self.run(on: &page)
    results.append(try Self.embeddedNewline())
    try ConformanceRatchet(upstreamFile: "a-element.html").verify(results)
  }

  @Test func aElementXHTML() throws {
    var page = try TestPage(path: "a-element-xhtml.xhtml", isXHTML: true)
    let results = try Self.run(on: &page)
    try ConformanceRatchet(upstreamFile: "a-element-xhtml.xhtml").verify(results)
  }

  /// `a-element.js`'s `runURLTests`, plus its "Loading data…" subtest.
  static func run(on page: inout TestPage) throws -> [ConformanceRatchet.Result] {
    var results = [ConformanceRatchet.Result(name: "Loading data\u{2026}", passed: true)]
    for fields in try URLDataFiles.urlTestCases() {
      guard let input = fields["input"] as? String,
        fields["relativeTo"] as? String != "any-base"
      else { continue }
      let caseBase = fields["base"] as? String
      if let caseBase, caseBase.hasPrefix("data:") || caseBase.hasPrefix("javascript:") {
        continue
      }
      let base = caseBase ?? "about:blank"
      page.setBase(base)
      let link = page.link("a", href: input)
      let passed: Bool
      if fields["failure"] as? Bool == true {
        passed = link.protocol(in: page.tree) == ":" && link.href(in: page.tree) == input
      } else {
        passed = components.allSatisfy { page.read($0, of: link) == fields[$0] as? String }
      }
      let name = ConformanceRatchet.escaped("Parsing: <\(input)> against <\(base)>")
      results.append(ConformanceRatchet.Result(name: name, passed: passed))
    }
    return results
  }

  /// `a-element.html`'s own subtest: an `href` holding a newline from the
  /// character reference `&#10;`, which the parser has already decoded.
  static func embeddedNewline() throws -> ConformanceRatchet.Result {
    var page = try TestPage(path: "a-element.html")
    let link = page.link(
      "a",
      href: "data:text/plain;charset=utf-8,first%20line\nsecond%20line"
    )
    let passed =
      link.href(in: page.tree) == "data:text/plain;charset=utf-8,first%20linesecond%20line"
    return ConformanceRatchet.Result(name: "Test that embedded 0x0A is stripped", passed: passed)
  }
}

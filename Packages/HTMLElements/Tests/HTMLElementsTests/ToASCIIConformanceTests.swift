import Testing
import WebURL

/// `url/toascii.window.js`, its `<a>` and `<area>` subtests: each host of
/// `toascii.json` in an `href`, then through the `host` and `hostname`
/// setters. WebURL runs the `URL` subtests.
@Suite struct ToASCIIConformanceTests {
  @Test func toASCIIOnAAndArea() throws {
    let entries = try URLDataFiles.json(named: "toascii.json") as? [Any] ?? []
    var results: [ConformanceRatchet.Result] = []
    for case let fields as [String: Any] in entries {
      guard let input = fields["input"] as? String else { continue }
      let output = fields["output"] as? String
      for localName in ["a", "area"] {
        let typeName = "<\(localName)>"
        results.append(
          ConformanceRatchet.Result(
            name: ConformanceRatchet.escaped("\(input) (using \(typeName))"),
            passed: try Self.href(input: input, output: output, on: localName)
          )
        )
        for setter in ["host", "hostname"] {
          results.append(
            ConformanceRatchet.Result(
              name: ConformanceRatchet.escaped("\(input) (using \(typeName).\(setter))"),
              passed: try Self.set(setter, input: input, output: output, on: localName)
            )
          )
        }
      }
    }
    try ConformanceRatchet(upstreamFile: "toascii.window.js").verify(results)
  }

  /// The first subtest. When the host is valid, upstream checks a `URL`
  /// whatever the element (its `makeURL("url", …)`), so this does too.
  static func href(input: String, output: String?, on localName: String) throws -> Bool {
    let href = "https://" + input + "/x"
    if let output {
      guard let url = WebURL(href) else { return false }
      let attributes = url.attributes
      return attributes.host == output && attributes.hostname == output
        && attributes.pathname == "/x" && attributes.href == "https://" + output + "/x"
    }
    var page = try TestPage(path: "toascii.window.html")
    let link = page.link(localName, href: href)
    return link.host(in: page.tree) == "" && link.hostname(in: page.tree) == ""
      && link.pathname(in: page.tree) == "" && link.href(in: page.tree) == href
  }

  /// The `host` and `hostname` subtests: set on a link to `https://x/x`.
  static func set(
    _ setter: String,
    input: String,
    output: String?,
    on localName: String
  ) throws -> Bool {
    var page = try TestPage(path: "toascii.window.html")
    let link = page.link(localName, href: "https://x/x")
    page.write(setter, input, to: link)
    return page.read(setter, of: link) == (output ?? "x")
  }
}

import Testing
import TextEncoding
import WebURL

/// Runs upstream's `percent-encoding.window.js` over `percent-encoding.json`.
/// Upstream serves a document in each encoding with a link to
/// `https://doesnotmatter.invalid/?<input>#<input>`, and checks that the
/// query is in that encoding and the fragment in UTF-8. Here the URL is
/// parsed with the encoding as its query encoding.
@Suite struct PercentEncodingConformanceTests {
  @Test func percentEncodingJSON() throws {
    let entries = try ConformanceSuite.json(named: "percent-encoding.json") as? [Any] ?? []
    var results: [ConformanceRatchet.Result] = []

    for entry in entries {
      guard let fields = entry as? [String: Any],
        let input = fields["input"] as? String,
        let outputs = fields["output"] as? [String: String],
        let utf8Output = outputs["utf-8"]
      else { continue }

      for (label, expected) in outputs.sorted(by: { $0.key < $1.key }) {
        let url = parse(input, label: label)
        let passed =
          url?.attributes.search == "?\(expected)" && url?.attributes.hash == "#\(utf8Output)"
        let name = ConformanceRatchet.caseName("Input \(input) with encoding \(label)")
        results.append(ConformanceRatchet.Result(name: name, passed: passed))
      }
    }

    #expect(results.count > 10)
    // Upstream's first subtest is the one that loads the file.
    let loading = ConformanceRatchet.Result(name: "Loading data\u{2026}", passed: !results.isEmpty)
    try ConformanceRatchet(upstreamFile: "percent-encoding.json").verify([loading] + results)
  }

  private func parse(_ input: String, label: String) -> WebURL? {
    guard let encoding = Encoding(label: label) else { return nil }
    let queryEncoding = TextEncodingQueryEncoding(encoding: encoding)
    return WebURL("https://doesnotmatter.invalid/?\(input)#\(input)", queryEncoding: queryEncoding)
  }
}

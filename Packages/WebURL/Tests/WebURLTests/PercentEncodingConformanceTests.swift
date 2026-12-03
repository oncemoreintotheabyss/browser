import Testing

@testable import WebURL

/// Runs `percent-encoding.json`. Upstream feeds each input through a URL's
/// query with several encodings; only UTF-8 applies here, with the
/// special-query percent-encode set.
@Suite struct PercentEncodingConformanceTests {
  @Test func percentEncodingJSON() throws {
    let entries = try ConformanceSuite.json(named: "percent-encoding.json") as? [Any] ?? []
    var results: [ConformanceRatchet.Result] = []

    for entry in entries {
      guard let fields = entry as? [String: Any],
        let input = fields["input"] as? String,
        let outputs = fields["output"] as? [String: String],
        let expected = outputs["utf-8"]
      else { continue }

      let actual = PercentEncodeSet.specialQuery.percentEncode(input)
      let name = ConformanceRatchet.caseName(input)
      results.append(ConformanceRatchet.Result(name: name, passed: actual == expected))
    }

    #expect(!results.isEmpty)
    try ConformanceRatchet(upstreamFile: "percent-encoding.json").verify(results)
  }
}

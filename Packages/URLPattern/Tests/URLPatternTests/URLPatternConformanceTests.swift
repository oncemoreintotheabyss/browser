import Testing

/// Runs upstream's `urlpattern.any.js` and its `urlpattern.https.any.js`
/// twin, which read `urlpatterntestdata.json`: one subtest per case, after
/// the one that loads the file.
@Suite struct URLPatternConformanceTests {
  @Test(arguments: ["urlpattern.any.js", "urlpattern.https.any.js"])
  func urlPatternTestData(upstreamFile: String) throws {
    let entries =
      try ConformanceSuite.json(
        named: "urlpatterntestdata.json", in: ConformanceSuite.urlPatternResourcesDirectory)
      as? [Any] ?? []
    let cases = entries.compactMap { ($0 as? [String: Any]).map(URLPatternDataCase.init) }
    #expect(cases.count > 300)
    let loading = ConformanceRatchet.Result(name: "Loading data...", passed: !cases.isEmpty)
    var seenNames: [String: Int] = [:]
    let results = cases.map { dataCase in
      // Upstream has a few cases with the same pattern and inputs; a count
      // keeps their names apart.
      var name = ConformanceRatchet.caseName(dataCase.name)
      seenNames[name, default: 0] += 1
      if let count = seenNames[name], count > 1 {
        name += " (\(count))"
      }
      return ConformanceRatchet.Result(name: name, passed: dataCase.passes())
    }
    try ConformanceRatchet(
      upstreamFile: upstreamFile, directory: "urlpattern", reportName: "wpt urlpattern"
    ).verify([loading] + results)
  }
}

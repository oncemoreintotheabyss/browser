import Testing
import URLPattern

/// Runs upstream's `tentative` files for the proposed `compareComponent()`
/// and `generate()`, which read their cases from data files: one subtest
/// per case, after the one that loads the file.
@Suite struct URLPatternTentativeConformanceTests {
  /// `urlpattern-compare.tentative.any.js` and its `.https` twin, through
  /// `resources/urlpattern-compare-test-data.json`.
  @Test(arguments: [
    "urlpattern-compare.tentative.any.js", "urlpattern-compare.tentative.https.any.js",
  ])
  func compareTestData(upstreamFile: String) throws {
    let entries = try Self.entries("urlpattern-compare-test-data.json")
    let results = entries.map { entry in
      ConformanceRatchet.Result(
        name: ConformanceRatchet.caseName(
          "Component: \(entry["component"] as? String ?? "")",
          "Left: \(URLPatternDataCase.json(entry["left"]))",
          "Right: \(URLPatternDataCase.json(entry["right"]))"),
        passed: Self.comparesAsExpected(entry))
    }
    try ConformanceRatchet(upstreamFile: upstreamFile).verify(Self.loading(entries) + results)
  }

  /// `urlpattern-generate.tentative.any.js`, through
  /// `resources/urlpattern-generate-test-data.json`.
  @Test func generateTestData() throws {
    let entries = try Self.entries("urlpattern-generate-test-data.json")
    let results = entries.map { entry in
      ConformanceRatchet.Result(
        name: ConformanceRatchet.caseName(
          "Pattern: \(URLPatternDataCase.json(entry["pattern"]))",
          "Component: \(entry["component"] as? String ?? "")",
          "Groups: \(URLPatternDataCase.json(entry["groups"]))"),
        passed: Self.generatesAsExpected(entry))
    }
    try ConformanceRatchet(upstreamFile: "urlpattern-generate.tentative.any.js")
      .verify(Self.loading(entries) + results)
  }

  private static func entries(_ name: String) throws -> [[String: Any]] {
    let entries = try ConformanceSuite.json(named: name) as? [Any] ?? []
    return entries.compactMap { $0 as? [String: Any] }
  }

  private static func loading(_ entries: [[String: Any]]) -> [ConformanceRatchet.Result] {
    [ConformanceRatchet.Result(name: "Loading data...", passed: !entries.isEmpty)]
  }

  /// Upstream compares left with right, right with left, and each with
  /// itself.
  private static func comparesAsExpected(_ entry: [String: Any]) -> Bool {
    guard let name = entry["component"] as? String,
      let component = URLPattern.Component(rawValue: name),
      let expected = entry["expected"] as? Int,
      let left = try? URLPattern(URLPatternArguments.input(entry["left"] ?? [:])),
      let right = try? URLPattern(URLPatternArguments.input(entry["right"] ?? [:]))
    else { return false }
    return URLPattern.compareComponent(component, left, right) == expected
      && URLPattern.compareComponent(component, right, left) == -expected
      && URLPattern.compareComponent(component, left, left) == 0
      && URLPattern.compareComponent(component, right, right) == 0
  }

  /// A null `expected` is a `TypeError`; a component name that is not one
  /// is the bindings' `TypeError`.
  private static func generatesAsExpected(_ entry: [String: Any]) -> Bool {
    guard let pattern = try? URLPattern(URLPatternArguments.input(entry["pattern"] ?? [:])) else {
      return false
    }
    let expected = entry["expected"] as? String
    guard let name = entry["component"] as? String,
      let component = URLPattern.Component(rawValue: name)
    else { return expected == nil }
    let groups = entry["groups"] as? [String: String] ?? [:]
    return (try? pattern.generate(component, groups: groups)) == expected
  }
}

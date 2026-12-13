import Testing
import URLPattern
import WebURL

/// Ports of the `urlpattern` test files whose cases are written in the
/// script rather than in a data file. Each upstream subtest passes when
/// every assertion in it holds.
@Suite struct URLPatternPortedConformanceTests {
  /// `urlpattern-hasregexpgroups.any.js`, through
  /// `resources/urlpattern-hasregexpgroups-tests.js`: one subtest.
  @Test func urlPatternHasRegExpGroupsAnyJS() throws {
    let result = ConformanceRatchet.Result(name: "(unnamed)", passed: hasRegExpGroupsHolds())
    try ConformanceRatchet(
      upstreamFile: "urlpattern-hasregexpgroups.any.js", directory: "urlpattern",
      reportName: "wpt urlpattern"
    ).verify([result])
  }

  /// `urlpattern-constructor.any.js`: two subtests.
  @Test func urlPatternConstructorAnyJS() throws {
    // A `URL` argument is converted to its serialization.
    let unclosedTokens = ["https://example.org/%(", "https://example.org/%((", "(\\"]
    let throwsOnUnclosedTokens = unclosedTokens.allSatisfy { pattern in
      (try? URLPattern(.string(WebURL(pattern)?.serialized ?? pattern))) == nil
    }
    let results = [
      ConformanceRatchet.Result(name: "Test unclosed token", passed: throwsOnUnclosedTokens),
      ConformanceRatchet.Result(
        name: "Test constructor with undefined", passed: (try? URLPattern()) != nil),
    ]
    try ConformanceRatchet(
      upstreamFile: "urlpattern-constructor.any.js", directory: "urlpattern",
      reportName: "wpt urlpattern"
    ).verify(results)
  }

  /// `urlpattern-empty-regexp-group.html`: two subtests.
  @Test func urlPatternEmptyRegexpGroupHTML() throws {
    let results = [
      ConformanceRatchet.Result(
        name: "URLPattern rejects an empty regexp group '()' with a TypeError",
        passed: (try? URLPattern(.components(URLPattern.Init(pathname: "()")))) == nil),
      ConformanceRatchet.Result(
        name: "URLPattern accepts a non-empty regexp group '(a)'",
        passed: (try? URLPattern(.components(URLPattern.Init(pathname: "(a)")))) != nil),
    ]
    try ConformanceRatchet(
      upstreamFile: "urlpattern-empty-regexp-group.html", directory: "urlpattern",
      reportName: "wpt urlpattern"
    ).verify(results)
  }

  private func hasRegExpGroupsHolds() -> Bool {
    guard hasRegExpGroups(URLPattern.Init()) == false else { return false }
    for component in URLPatternDataCase.componentNames {
      var expectations = [
        "*": false, ":foo": false, ":foo?": false, ":foo(hi)": true, "(hi)": true,
      ]
      if component != "protocol", component != "port" {
        expectations["a-{:hello}-z-*-a"] = false
        expectations["a-(hi)-z-(lo)-a"] = true
      }
      for (pattern, expected) in expectations {
        let components = URLPatternArguments.input([component: pattern])
        guard case .components(let patternInit) = components,
          hasRegExpGroups(patternInit) == expected
        else { return false }
      }
    }
    return hasRegExpGroups(URLPattern.Init(pathname: "/a/:foo/:baz?/b/*")) == false
      && hasRegExpGroups(URLPattern.Init(pathname: "/a/:foo/:baz([a-z]+)?/b/*")) == true
  }

  /// Whether the pattern has regexp groups; nil when it cannot be made.
  private func hasRegExpGroups(_ patternInit: URLPattern.Init) -> Bool? {
    (try? URLPattern(.components(patternInit)))?.hasRegExpGroups
  }
}

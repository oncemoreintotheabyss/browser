import PageFetching
import ScriptEngineInterface
import Testing

/// What a page's `Headers` class is told by Fetch's rules (`PageHeaderRules`).
@Suite struct PageHeaderRulesTests {
  private let rules = PageHeaderRules()

  @Test func aNoCORSRequestKeepsOnlySafelistedNames() {
    #expect(rules.isNoCORSSafelistedRequestHeaderName("Content-Type"))
    #expect(!rules.isNoCORSSafelistedRequestHeaderName("Range"))
    #expect(!rules.isNoCORSSafelistedRequestHeaderName("X-Requested-With"))
  }

  @Test func headersAreSortedAndCombined() {
    let headers = [
      HeaderEntry(name: "B", value: "1"), HeaderEntry(name: "a", value: "2"),
      HeaderEntry(name: "b", value: "3"),
    ]
    #expect(rules.combinedValue(of: "b", in: headers) == "1, 3")
    #expect(rules.sortedAndCombined(headers).map(\.name) == ["a", "b"])
  }
}

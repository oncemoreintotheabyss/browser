import Testing

@testable import HTTPCache

/// `No-Vary-Search`: which query parameters, and whether their order, a stored response
/// varies on (WICG nav-speculation, as the tentative web-platform-tests expect).
///
/// https://httpwg.org/http-extensions/draft-ietf-httpbis-no-vary-search.html
@Suite struct NoVarySearchTests {
  static let base = "https://example.com/page"

  static func equivalent(_ value: String?, _ first: String, _ second: String) -> Bool {
    NoVarySearch(value).isEquivalent(base + first, base + second)
  }

  @Test(arguments: [
    nil, "", "key-order=?0", "params=?0", "params=1", "params=(1)", "key-order=1",
    "except=(\"a\")", "params=(\"a\"), except=(\"b\")", "params=?0, except=(\"b\")", "(",
  ])
  func valuesThatChangeNothingAreTheDefault(value: String?) {
    #expect(NoVarySearch(value).isDefault)
  }

  @Test(arguments: ["params", "key-order", "params=(\"a\")", "params, except=(\"a\")"])
  func otherValuesAreNot(value: String) {
    #expect(!NoVarySearch(value).isDefault)
  }

  @Test func theDefaultComparesQueriesExactly() {
    #expect(Self.equivalent(nil, "?a=1", "?a=1"))
    #expect(!Self.equivalent(nil, "?a=1", "?a=%31"))
    #expect(!Self.equivalent(nil, "", "?"))
  }

  @Test func theRestOfTheURLMustBeTheSame() {
    #expect(!NoVarySearch("params").isEquivalent(Self.base + "?a=1", Self.base + "s?a=1"))
  }

  @Test func paramsIgnoresEveryParameter() {
    #expect(Self.equivalent("params", "?a=1&b=2", ""))
    #expect(Self.equivalent("params=?1", "?a=1", "?"))
  }

  @Test func paramsWithExceptVariesOnlyOnThose() {
    let value = "params, except=(\"id\")"
    #expect(Self.equivalent(value, "?id=1&x=2", "?x=3&id=1"))
    #expect(!Self.equivalent(value, "?id=1&x=2", "?id=2&x=2"))
  }

  @Test func namedParamsAreIgnored() {
    let value = "params=(\"a\" \"b\")"
    #expect(Self.equivalent(value, "?a=1&b=2&c=3", "?a=9&c=3"))
    #expect(!Self.equivalent(value, "?a=1&c=3", "?a=1&c=4"))
  }

  @Test func namesAreDecodedLikeAQuery() {
    #expect(Self.equivalent("params=(\"a+b%3D\")", "?a%20b%3D=1&c=3", "?c=3"))
  }

  @Test func keyOrderIgnoresTheOrderOfNames() {
    #expect(Self.equivalent("key-order", "?a=1&b=2", "?b=2&a=1"))
    #expect(!Self.equivalent("key-order", "?a=1&a=2", "?a=2&a=1"))
    #expect(!Self.equivalent(nil, "?a=1&b=2", "?b=2&a=1"))
  }

  @Test func unknownKeysAreIgnored() {
    #expect(Self.equivalent("key-order, future=1", "?a=1&b=2", "?b=2&a=1"))
  }
}

import Testing
import URLPattern
import WebURL

@Suite struct URLPatternTests {
  @Test func matchesAURLStringAndReturnsItsGroups() throws {
    let pattern = try URLPattern(.string("https://example.com/books/:id"))
    let result = try pattern.exec(.string("https://example.com/books/12"))
    #expect(result?.pathname.groups.map(\.name) == ["id"])
    #expect(result?.pathname.groups.map(\.value) == ["12"])
    #expect(try pattern.test(.string("https://example.com/books/12/x")) == false)
  }

  @Test func normalizesItsComponentPatterns() throws {
    #expect(try URLPattern(.string("HTTPS://example.com")).protocol == "https")
    let pattern = try URLPattern(.string("https://example.com:443/a b"))
    #expect(pattern.port == "")
    #expect(pattern.pathname == "/a%20b")
    #expect(pattern.search == "*")
  }

  @Test func defaultsMissingComponentsToWildcards() throws {
    let pattern = try URLPattern(.components(URLPattern.Init(pathname: "/foo/:bar?")))
    #expect(pattern.hostname == "*")
    #expect(try pattern.test(.components(URLPattern.Init(pathname: "/foo"))))
    #expect(try pattern.test(.string("https://a.example/foo/x")))
  }

  @Test func resolvesARelativePatternAgainstItsBaseURL() throws {
    let pattern = try URLPattern(.string("/b/*"), baseURL: "https://example.com/a")
    #expect(pattern.hostname == "example.com")
    #expect(try pattern.test(.string("../b/c", ), baseURL: "https://example.com/a/"))
  }

  @Test func rejectsARelativePatternWithoutABaseURL() {
    #expect(throws: URLPatternError.self) { try URLPattern(.string("/a")) }
  }

  @Test func reportsRegexpGroups() throws {
    #expect(try URLPattern(.components(URLPattern.Init(pathname: "/(\\d+)"))).hasRegExpGroups)
    #expect(try URLPattern(.components(URLPattern.Init(pathname: "/:a"))).hasRegExpGroups == false)
  }

  @Test func ignoresCaseWhenAsked() throws {
    let pattern = try URLPattern(
      .components(URLPattern.Init(pathname: "/foo")), options: URLPattern.Options(ignoreCase: true))
    #expect(try pattern.test(.components(URLPattern.Init(pathname: "/FOO"))))
  }
}

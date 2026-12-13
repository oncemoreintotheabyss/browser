import Testing

@testable import URLPattern

@Suite struct PatternRegexpMatcherTests {
  @Test func returnsEveryCaptureOrNilForNoMatch() throws {
    let matcher = try PatternRegexpMatcher(source: "^(a)(x)?(b+)$", ignoresCase: false)
    #expect(matcher.exec("abb") == ["a", nil, "bb"])
    #expect(matcher.exec("ab c") == nil)
  }

  @Test func returnsNoCapturesForAnExpressionWithoutGroups() throws {
    let matcher = try PatternRegexpMatcher(source: "^\\/foo$", ignoresCase: false)
    #expect(matcher.exec("/foo") == [])
  }

  @Test func ignoresCaseWhenAsked() throws {
    let matcher = try PatternRegexpMatcher(source: "^foo$", ignoresCase: true)
    #expect(matcher.exec("FoO") == [])
  }

  @Test func capturesCodePointsOutsideTheBasicPlane() throws {
    let matcher = try PatternRegexpMatcher(source: "^(.)$", ignoresCase: false)
    #expect(matcher.exec("\u{1F6B2}") == ["\u{1F6B2}"])
  }

  @Test func rejectsAnInvalidExpression() {
    #expect(throws: URLPatternError.self) {
      try PatternRegexpMatcher(source: "^([a-$", ignoresCase: false)
    }
  }
}

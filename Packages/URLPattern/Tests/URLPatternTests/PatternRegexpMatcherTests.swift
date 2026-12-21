import Testing

@testable import URLPattern

@Suite struct PatternRegexpMatcherTests {
  @Test func returnsEveryCaptureOrNilForNoMatch() throws {
    let matcher = try PatternRegexpMatcher(source: "^(a)(x)?(b+)$", ignoresCase: false)
    #expect(matcher.exec("abb") == ["a", nil, "bb"])
    #expect(matcher.exec("ab c") == nil)
  }

  @Test func stopsAtJSRegExpsDefaultStepLimit() throws {
    let matcher = try PatternRegexpMatcher(source: "^(a+)+$", ignoresCase: false)
    #expect(matcher.stepLimit == 100_000_000)
  }

  @Test func treatsReachingTheStepLimitAsNoMatch() throws {
    let matcher = try PatternRegexpMatcher(source: "^(a+)+$", ignoresCase: false, stepLimit: 10_000)
    let input = String(repeating: "a", count: 40) + "b"
    #expect(matcher.exec(input) == nil)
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

  @Test func matchesAnyCodePointWithASegmentWildcardWithoutDelimiter() throws {
    let matcher = try PatternRegexpMatcher(source: "^([^]+?)$", ignoresCase: false)
    #expect(matcher.exec("a/b") == ["a/b"])
  }

  @Test func neverMatchesAnEmptyClass() throws {
    let matcher = try PatternRegexpMatcher(source: "^a[]?$", ignoresCase: false)
    #expect(matcher.exec("a") == [])
    #expect(matcher.exec("ab") == nil)
  }

  @Test func leavesAGroupUndefinedWhenItsIterationMatchedEmpty() throws {
    let matcher = try PatternRegexpMatcher(source: "^(a*)*", ignoresCase: false)
    #expect(matcher.exec("b") == [nil])
  }

  @Test func rejectsAnInvalidExpression() {
    #expect(throws: URLPatternError.self) {
      try PatternRegexpMatcher(source: "^([a-$", ignoresCase: false)
    }
  }

  @Test(arguments: ["\\H", "\\m", "\\", "a++", "(?>a)", "[(]"])
  func rejectsWhatTheUnicodeSetsFlagRejects(source: String) {
    #expect(throws: URLPatternError.self) {
      try PatternRegexpMatcher(source: source, ignoresCase: false)
    }
  }
}

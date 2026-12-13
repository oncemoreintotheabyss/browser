import Testing

@testable import URLPattern

@Suite struct PatternParserTests {
  private func parse(_ input: String, options: PatternOptions = .pathname) throws -> [PatternPart] {
    try PatternParser.parse(input, options: options) { value throws(URLPatternError) in value }
  }

  private func regexp(_ input: String, options: PatternOptions = .pathname) throws -> PatternRegexp
  {
    PatternRegexpGenerator(options: options).generate(try parse(input, options: options))
  }

  private func patternString(_ input: String, options: PatternOptions = .pathname) throws -> String
  {
    PatternStringGenerator(options: options).generate(try parse(input, options: options))
  }

  @Test func collectsFixedTextIntoOnePart() throws {
    #expect(
      try parse("/a{b}\\:c") == [PatternPart(kind: .fixedText, value: "/ab:c", modifier: .none)])
  }

  @Test func takesThePrefixCodePointIntoTheGroup() throws {
    let parts = try parse("/foo/:bar?")
    #expect(parts.count == 2)
    #expect(parts[0] == PatternPart(kind: .fixedText, value: "/foo", modifier: .none))
    #expect(
      parts[1]
        == PatternPart(
          kind: .segmentWildcard, value: "", modifier: .optional, name: "bar", prefix: "/"))
  }

  @Test func namesUnnamedGroupsByNumber() throws {
    let parts = try parse("/(\\d+)/*")
    #expect(parts.map(\.name) == ["0", "1"])
    #expect(parts.map(\.kind) == [.regexp, .fullWildcard])
  }

  @Test func treatsARegexpEqualToAWildcardAsTheWildcard() throws {
    #expect(try parse("(.*)").map(\.kind) == [.fullWildcard])
    #expect(try parse(":a([^\\/]+?)").map(\.kind) == [.segmentWildcard])
  }

  @Test func rejectsDuplicateNamesAndUnclosedBraces() {
    #expect(throws: URLPatternError.self) { try parse(":a/:a") }
    #expect(throws: URLPatternError.self) { try parse("{a") }
    #expect(throws: URLPatternError.self) { try parse("a}") }
  }

  @Test func generatesTheRegularExpression() throws {
    #expect(try regexp("/foo/:bar?").source == "^\\/foo(?:\\/([^\\/]+?))?$")
    #expect(try regexp("/foo/:bar?").groupNames == ["bar"])
    #expect(try regexp("*", options: .default).source == "^(.*)$")
    #expect(try regexp("{a.}?", options: .default).source == "^(?:a\\.)?$")
    #expect(
      try regexp("/:a+").source == "^(?:\\/((?:[^\\/]+?)(?:\\/(?:[^\\/]+?))*))$")
    #expect(try regexp("(\\d+)*", options: .default).source == "^((?:\\d+)*)$")
  }

  @Test func generatesTheNormalizedPatternString() throws {
    #expect(try patternString("/foo/:bar?") == "/foo/:bar?")
    #expect(try patternString("/(.*)") == "/*")
    #expect(try patternString("{/a}?{b}") == "{/a}?b")
    #expect(try patternString(":a{b}") == "{:a}b")
    #expect(try patternString("{:a\\b}") == "{:a\\b}")
    #expect(try patternString("{:a}{:b}") == ":a:b")
    #expect(try patternString(":a(foo)") == ":a(foo)")
    #expect(try patternString("{x:a}") == "{x:a}")
  }
}

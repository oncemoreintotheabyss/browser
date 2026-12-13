import Testing

@testable import URLPattern

@Suite struct ECMAScriptRegexpTranslatorTests {
  private let translator = ECMAScriptRegexpTranslator()

  @Test func rewritesTheClassesICUCannotRead() throws {
    #expect(try translator.icuPattern(from: "^([^]+?)$") == "^([\\s\\S]+?)$")
    #expect(try translator.icuPattern(from: "a[]b") == "a(?!)b")
  }

  @Test func leavesEscapedBracketsAndOtherClassesAlone() throws {
    #expect(try translator.icuPattern(from: "\\[^]") == "\\[^]")
    #expect(try translator.icuPattern(from: "[^\\]]") == "[^\\]]")
    #expect(try translator.icuPattern(from: "[a[]") == "[a[]")
  }

  @Test func rejectsEscapesECMAScriptDoesNotHave() {
    for source in ["\\H", "\\m", "\\"] {
      #expect(throws: URLPatternError.self) { try translator.icuPattern(from: source) }
    }
  }

  @Test func keepsEscapesECMAScriptHas() throws {
    #expect(try translator.icuPattern(from: "\\d\\/\\u0041\\p{L}") == "\\d\\/\\u0041\\p{L}")
  }

  @Test func matchesAnyCodePointWithASegmentWildcardWithoutDelimiter() throws {
    let matcher = try PatternRegexpMatcher(source: "^([^]+?)$", ignoresCase: false)
    #expect(matcher.exec("a/b") == ["a/b"])
  }
}

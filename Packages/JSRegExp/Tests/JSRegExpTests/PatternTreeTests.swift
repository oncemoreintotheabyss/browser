import Testing

@testable import JSRegExp

@Suite struct PatternTreeTests {
  @Test func emptyPattern() throws {
    #expect(try root("") == .alternative([]))
  }

  @Test func disjunctionOfAlternatives() throws {
    #expect(
      try root("ab|c|")
        == .disjunction([
          .alternative([character("a"), character("b")]), character("c"), .alternative([]),
        ]))
  }

  @Test func quantifiers() throws {
    let star = JSRegExpQuantifier(minimum: 0, maximum: nil, isGreedy: true)
    let lazyPlus = JSRegExpQuantifier(minimum: 1, maximum: nil, isGreedy: false)
    let range = JSRegExpQuantifier(minimum: 2, maximum: 5, isGreedy: true)
    let atLeast = JSRegExpQuantifier(minimum: 3, maximum: nil, isGreedy: false)
    #expect(
      try root("a*b+?c{2,5}d{3,}?")
        == .alternative([
          .quantified(character("a"), star), .quantified(character("b"), lazyPlus),
          .quantified(character("c"), range), .quantified(character("d"), atLeast),
        ]))
  }

  @Test func hugeQuantifierSaturates() throws {
    let quantified = try root("a{9007199254740991,99999999999999999999999}")
    let expected = JSRegExpQuantifier(minimum: 9_007_199_254_740_991, maximum: .max, isGreedy: true)
    #expect(quantified == .quantified(character("a"), expected))
  }

  @Test func groupsAreNumberedByOpeningParenthesis() throws {
    let pattern = try parse("((a)(?<name>b))(?:c)")
    #expect(pattern.captureCount == 3)
    #expect(pattern.groupNames == [nil, nil, nil, "name"])
    let inner = JSRegExpNode.alternative([
      .capturingGroup(JSRegExpCapturingGroup(index: 2, name: nil, body: character("a"))),
      .capturingGroup(JSRegExpCapturingGroup(index: 3, name: "name", body: character("b"))),
    ])
    #expect(
      pattern.root
        == .alternative([
          .capturingGroup(JSRegExpCapturingGroup(index: 1, name: nil, body: inner)),
          .group(.none, character("c")),
        ]))
  }

  @Test func modifiers() throws {
    let modifiers = JSRegExpModifiers(added: [.ignoreCase, .dotAll], removed: [.multiline])
    #expect(try root("(?is-m:a)") == .group(modifiers, character("a")))
  }

  @Test func assertionsAndLookarounds() throws {
    #expect(
      try root("^\\b\\B(?=a)(?!b)(?<=c)(?<!d)$")
        == .alternative([
          .assertion(.start), .assertion(.wordBoundary), .assertion(.notWordBoundary),
          .lookaround(.lookahead, character("a")), .lookaround(.negativeLookahead, character("b")),
          .lookaround(.lookbehind, character("c")),
          .lookaround(.negativeLookbehind, character("d")),
          .assertion(.end),
        ]))
  }

  @Test func backreferences() throws {
    #expect(
      try root("(?<x>a)\\k<x>\\1")
        == .alternative([
          .capturingGroup(JSRegExpCapturingGroup(index: 1, name: "x", body: character("a"))),
          .backreference(.named("x")), .backreference(.numbered(1)),
        ]))
  }

  @Test func forwardReference() throws {
    #expect(
      try root("\\1(a)")
        == .alternative([
          .backreference(.numbered(1)),
          .capturingGroup(JSRegExpCapturingGroup(index: 1, name: nil, body: character("a"))),
        ]))
  }

  @Test func duplicateNamesInAlternatives() throws {
    let pattern = try parse("(?<a>x)|(?<a>y)")
    #expect(pattern.groupIndices(named: "a") == [1, 2])
  }

  @Test func characterEscapes() throws {
    #expect(
      try root("\\t\\n\\v\\f\\r\\cJ\\0\\x41\\u0042\\/")
        == .alternative([
          .character(9), .character(10), .character(11), .character(12), .character(13),
          .character(10), .character(0), character("A"), character("B"), character("/"),
        ]))
  }

  @Test func unicodeEscapesInUnicodeMode() throws {
    #expect(
      try root("\\u{1F600}\\uD83D\\uDE00\\uD83D", "u")
        == .alternative([
          .character(0x1F600), .character(0x1F600), .character(0xD83D),
        ]))
    #expect(try root("\\uD83D\\uDE00") == .alternative([.character(0xD83D), .character(0xDE00)]))
  }

  @Test func surrogatePairIsOneCharacterOnlyInUnicodeMode() throws {
    #expect(try root("😀", "u") == .character(0x1F600))
    #expect(try root("😀") == .alternative([.character(0xD83D), .character(0xDE00)]))
  }

  @Test func classEscapes() throws {
    #expect(
      try root("\\d\\D\\s\\S\\w\\W")
        == .alternative([
          .classEscape(.digit), .classEscape(.notDigit), .classEscape(.whiteSpace),
          .classEscape(.notWhiteSpace), .classEscape(.word), .classEscape(.notWord),
        ]))
  }

  @Test func propertyEscapes() throws {
    #expect(
      try root("\\p{Lu}\\p{gc=Letter}\\P{Script=Latn}\\p{scx=Grek}\\p{ASCII}", "u")
        == .alternative([
          .classEscape(.property(.generalCategory("Uppercase_Letter"))),
          .classEscape(.property(.generalCategory("Letter"))),
          .classEscape(.notProperty(.script("Latin"))),
          .classEscape(.property(.scriptExtensions("Greek"))),
          .classEscape(.property(.binary("ASCII"))),
        ]))
    #expect(try root("\\p{RGI_Emoji}", "v") == .classEscape(.property(.ofStrings("RGI_Emoji"))))
  }
}

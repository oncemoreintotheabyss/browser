import Testing

@testable import JSRegExp

/// The examples in the notes of ECMA-262 22.2.2, and the behaviors they describe.
@Suite struct MatcherTests {
  @Test func alternativesAreTriedInOrder() throws {
    #expect(try exec("a|ab", "", "abc") == ["a"])
    #expect(
      try exec("((a)|(ab))((c)|(bc))", "", "abc") == ["abc", "a", "a", nil, "bc", nil, "bc"])
  }

  @Test func greedyAndLazyQuantifiers() throws {
    #expect(try exec("a[a-z]{2,4}", "", "abcdefghi") == ["abcde"])
    #expect(try exec("a[a-z]{2,4}?", "", "abcdefghi") == ["abc"])
    #expect(try exec("(aa|aabaac|ba|b|c)*", "", "aabaac") == ["aaba", "ba"])
  }

  @Test func backreferenceComputesGreatestCommonDivisor() throws {
    #expect(
      try exec("^(a+)\\1*,\\1+$", "", "aaaaaaaaaa,aaaaaaaaaaaaaaa") == [
        "aaaaaaaaaa,aaaaaaaaaaaaaaa", "aaaaa",
      ])
  }

  @Test func eachIterationClearsTheAtomsCaptures() throws {
    #expect(
      try exec("(z)((a+)?(b+)?(c))*", "", "zaacbbbcac") == ["zaacbbbcac", "z", "ac", "a", nil, "c"])
  }

  @Test func emptyIterationsStopRepetition() throws {
    #expect(try exec("(a*)*", "", "b") == ["", nil])
    #expect(try exec("(a*)b\\1+", "", "baaaac") == ["b", ""])
    #expect(try exec("(?:a?)*?b", "", "ab") == ["ab"])
  }

  @Test func lookaheadIsNotBacktrackedInto() throws {
    #expect(try exec("(?=(a+))", "", "baaabac") == ["", "aaa"])
    #expect(try matchIndex("(?=(a+))", "", "baaabac") == 1)
    #expect(try exec("(?=(a+))a*b\\1", "", "baaabac") == ["aba", "a"])
    #expect(
      try exec("(.*?)a(?!(a+)b\\2c)\\2(.*)", "", "baaabaac") == ["baaabaac", "ba", nil, "abaac"])
  }

  @Test func lookbehindMatchesRightToLeft() throws {
    #expect(try exec("(?<=\\$)\\d+(\\.\\d*)?", "", "cost $10.53") == ["10.53", ".53"])
    #expect(try exec("(?<=(\\d+)(\\d+))$", "", "1053") == ["", "1", "053"])
    #expect(try exec("(?<=\\1(a))b", "", "aab") == ["b", "a"])
    #expect(try exec("(?<!a)b", "", "abcb") == ["b"])
    #expect(try matchIndex("(?<!a)b", "", "abcb") == 3)
  }

  @Test func caseInsensitiveWithoutUnicodeUsesUppercase() throws {
    #expect(try !test("\\u212A", "i", "k"))
    #expect(try !test("[a-z]", "i", "\u{017F}"))
    #expect(try test("[E-F]", "i", "e"))
    #expect(try test("[E-f]", "i", "_"))
    #expect(try !test("ß", "i", "SS"))
    #expect(try test("[ω]", "i", "Ω"))
    #expect(try !test("[ω]", "i", "\u{2126}"))
  }

  @Test func caseInsensitiveWithUnicodeUsesSimpleCaseFolding() throws {
    #expect(try test("\\u212A", "iu", "k"))
    #expect(try test("[a-z]", "ui", "\u{017F}"))
    #expect(try test("[ω]", "ui", "\u{2126}"))
    #expect(try test("\\w", "ui", "\u{017F}"))
    #expect(try !test("\\W", "ui", "S"))
    #expect(try test("^\\u{10400}$", "ui", "\u{10428}"))
  }

  @Test func caseInsensitiveBackreference() throws {
    #expect(try test("^(a)\\1$", "i", "aA"))
    #expect(try !test("^(a)\\1$", "", "aA"))
  }

  @Test func dotAndLineTerminators() throws {
    #expect(try !test(".", "", "\n"))
    #expect(try test(".", "s", "\u{2028}"))
    #expect(try test("^.$", "u", "😀"))
    #expect(try !test("^.$", "", "😀"))
  }

  @Test func anchorsAndMultiline() throws {
    #expect(try exec("^b", "", "a\nb") == nil)
    #expect(try exec("^b", "m", "a\nb") == ["b"])
    #expect(try exec("a$", "m", "a\nb") == ["a"])
  }

  @Test func wordBoundaries() throws {
    #expect(try exec("\\bro", "", "pilot\nsoviet robot\topenoffice") == ["ro"])
    #expect(try exec("\\B\\w", "", "devils arise") == ["e"])
  }

  @Test func stickyAndGlobalStartPositions() throws {
    #expect(try matchIndex("a", "y", "ba", lastIndex: 1) == 1)
    #expect(try matchIndex("a", "y", "bba", lastIndex: 1) == nil)
    #expect(try matchIndex("a", "g", "aba", lastIndex: 1) == 2)
    #expect(try matchIndex("a", "", "aba", lastIndex: 1) == 0)
    #expect(try matchIndex("a", "g", "aba", lastIndex: 4) == nil)
  }

  @Test func unicodeModeStepsOverSurrogatePairs() throws {
    #expect(try matchIndex("\\udf06", "u", "\u{1D306}") == nil)
    #expect(try matchIndex("\\udf06", "", "\u{1D306}") == 1)
    #expect(try exec("", "gu", "\u{1D306}", lastIndex: 1) == [""])
  }

  @Test func unicodeBackreferenceDoesNotMatchHalfOfAPair() throws {
    let forward = JSRegExpMatcher(pattern: try parse("foo(.+)bar\\1", "u"))
    let foo: [UInt16] = Array("foo".utf16)
    let bar: [UInt16] = Array("bar".utf16)
    #expect(try forward.exec(foo + [0xD834] + bar + [0xD834, 0xDC00], lastIndex: 0) == nil)
    #expect(try forward.exec(foo + [0xD834] + bar + [0xD834, 0x41], lastIndex: 0) != nil)
    let backward = JSRegExpMatcher(pattern: try parse("(?<=\\1bar(.+))$", "u"))
    #expect(try backward.exec([0xD834, 0xDC00] + bar + [0xDC00], lastIndex: 0) == nil)
    #expect(try backward.exec([0x41, 0xDC00] + bar + [0xDC00], lastIndex: 0) != nil)
  }

  @Test func namedGroupsWithTheSameName() throws {
    let matcher = JSRegExpMatcher(pattern: try parse("(?<a>x)|(?<a>y)"))
    let match = try #require(try matcher.exec(Array("y".utf16), lastIndex: 0))
    #expect(matcher.range(ofGroupNamed: "a", in: match) == 0..<1)
    #expect(match.captures == [0..<1, nil, 0..<1])
  }

  @Test func modifiersChangeFlagsInsideTheGroup() throws {
    #expect(try test("^(?i:a)b$", "", "Ab"))
    #expect(try !test("^(?i:a)b$", "", "AB"))
    #expect(try test("^(?-i:a)b$", "i", "aB"))
    #expect(try !test("^(?-i:a)b$", "i", "AB"))
    #expect(try test("^(?s:.)$", "", "\n"))
    #expect(try test("(?m:^b)", "", "a\nb"))
  }

  @Test func classSetsWithStrings() throws {
    #expect(try exec("[\\q{abc|a}]", "v", "abc") == ["abc"])
    #expect(try exec("^[\\q{abc|a}x]+$", "v", "axabc") == ["axabc"])
    #expect(try test("^[\\p{L}--[a-z]]$", "v", "A"))
    #expect(try !test("^[\\p{L}--[a-z]]$", "v", "a"))
    #expect(try test("^[[a-z]&&[aeiou]]$", "v", "e"))
    #expect(try !test("^[[a-z]&&[aeiou]]$", "v", "b"))
    #expect(try test("^\\p{RGI_Emoji}$", "v", "👨‍👩‍👧"))
    #expect(try test("^[\\q{}]$", "v", ""))
  }

  @Test func propertyEscapes() throws {
    #expect(try test("^\\p{Lu}+$", "u", "ABÇ"))
    #expect(try !test("\\p{Lu}", "u", "abc"))
    #expect(try test("^\\p{Script=Greek}$", "u", "α"))
    #expect(try test("^\\p{scx=Deva}$", "u", "\u{0964}"))
    #expect(try !test("^\\p{sc=Deva}$", "u", "\u{0964}"))
    #expect(try test("^\\P{ASCII}$", "u", "é"))
    #expect(try test("^\\p{Any}$", "u", "\u{10FFFF}"))
    #expect(try test("^\\p{Assigned}$", "u", "a"))
  }
}

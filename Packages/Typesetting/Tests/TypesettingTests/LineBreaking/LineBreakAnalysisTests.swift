import Testing

@testable import Typesetting

/// The line breaking algorithm on cases small enough to check by hand.
@Suite struct LineBreakAnalysisTests {
  /// The text with `|` where a line may break and `!` where it must.
  static func marked(_ text: String, analysis: LineBreakAnalysis = LineBreakAnalysis()) -> String {
    let scalars = Array(text.unicodeScalars)
    let opportunities = analysis.opportunities(in: scalars)
    var result = String.UnicodeScalarView()
    for (index, scalar) in scalars.enumerated() {
      switch opportunities[index] {
      case .allowed: result.append("|")
      case .mandatory: result.append("!")
      case .prohibited: break
      }
      result.append(scalar)
    }
    return String(result)
  }

  @Test func emptyTextHasOneProhibitedPosition() {
    #expect(LineBreakAnalysis().opportunities(in: []) == [.prohibited])
  }

  @Test func theEndOfTextIsAMandatoryBreak() {
    #expect(LineBreakAnalysis().opportunities(in: ["a"]) == [.prohibited, .mandatory])
  }

  @Test func wordsBreakAfterTheirSpaces() {
    #expect(Self.marked("the quick  brown fox") == "the |quick  |brown |fox")
  }

  @Test func newlinesAreMandatoryBreaks() {
    #expect(Self.marked("a\nb\r\nc\rd") == "a\n!b\r\n!c\r!d")
  }

  @Test func punctuationStaysWithItsWord() {
    #expect(Self.marked("Hello, (big) world!") == "Hello, |(big) |world!")
    #expect(
      Self.marked("\u{201C}Hi there,\u{201D} she said.") == "\u{201C}Hi |there,\u{201D} |she |said."
    )
  }

  @Test func hyphensAllowABreakAfterThem() {
    #expect(Self.marked("well-known fact") == "well-|known |fact")
    #expect(Self.marked("a -b") == "a |-b")
  }

  @Test func numbersAreNotBroken() {
    #expect(Self.marked("costs $1,234.50 or 12% more") == "costs |$1,234.50 |or |12% |more")
  }

  @Test func noBreakSpaceAndWordJoinerGlue() {
    #expect(Self.marked("10\u{A0}km away") == "10\u{A0}km |away")
    #expect(Self.marked("a\u{2060} b") == "a\u{2060} |b")
  }

  @Test func zeroWidthSpaceAllowsABreak() {
    #expect(Self.marked("super\u{200B}califragilistic") == "super\u{200B}|califragilistic")
  }

  @Test func ideographsBreakBetweenEachOther() {
    #expect(Self.marked("日本語。テスト") == "日|本|語。|テ|ス|ト")
  }

  @Test func smallKanaStartALineOnlyWhenAskedTo() {
    var loose = LineBreakAnalysis()
    loose.unitBuilder.treatsConditionalStartersAsNonstarters = false

    #expect(Self.marked("キャット") == "キャッ|ト")
    #expect(Self.marked("キャット", analysis: loose) == "キ|ャ|ッ|ト")
  }

  @Test func wordBreakBreakAllBreaksBetweenLettersAndDigits() {
    var breakAll = LineBreakAnalysis()
    breakAll.unitBuilder.wordBreak = .breakAll

    #expect(Self.marked("ab 12", analysis: breakAll) == "a|b |1|2")
    #expect(Self.marked("\u{05D0}\u{05D1}", analysis: breakAll) == "\u{05D0}|\u{05D1}")
  }

  @Test func wordBreakKeepAllKeepsIdeographsAndHangulTogether() {
    var keepAll = LineBreakAnalysis()
    keepAll.unitBuilder.wordBreak = .keepAll

    #expect(Self.marked("한국어 문장") == "한|국|어 |문|장")
    #expect(Self.marked("한국어 문장", analysis: keepAll) == "한국어 |문장")
    #expect(Self.marked("日本語。テスト", analysis: keepAll) == "日本語。|テスト")
  }

  @Test func combiningMarksAndEmojiSequencesStayWhole() {
    #expect(Self.marked("e\u{301}e\u{301} a") == "e\u{301}e\u{301} |a")
    #expect(Self.marked("👩‍👧👍🏽🇯🇵🇫🇷") == "👩‍👧|👍🏽|🇯🇵|🇫🇷")
  }

  @Test func urlsBreakAfterSlashes() {
    #expect(Self.marked("example.com/path/to") == "example.com/|path/|to")
  }
}

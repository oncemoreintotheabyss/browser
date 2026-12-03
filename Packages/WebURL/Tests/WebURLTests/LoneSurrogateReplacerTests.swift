import Testing

@Suite struct LoneSurrogateReplacerTests {
  /// A JSON escape for one UTF-16 code unit, given as four hex digits.
  private func escape(_ hexDigits: String) -> String {
    "\\" + "u" + hexDigits
  }

  private var replacement: String {
    escape("FFFD")
  }

  private func replaced(_ json: String) -> String {
    let bytes = LoneSurrogateReplacer().replacingLoneSurrogates(in: Array(json.utf8))
    return String(bytes.map { Character(Unicode.Scalar($0)) })
  }

  @Test func replacesALoneHighSurrogate() {
    #expect(replaced("\"a" + escape("D800") + "b\"") == "\"a" + replacement + "b\"")
    #expect(replaced(escape("DBFF")) == replacement)
  }

  @Test func replacesALoneLowSurrogate() {
    #expect(replaced("\"a" + escape("dfff") + "b\"") == "\"a" + replacement + "b\"")
    #expect(replaced(escape("DC00")) == replacement)
  }

  @Test func replacesOnlyTheUnpairedSurrogatesInARun() {
    let input = escape("D800") + escape("D801") + escape("DFFE") + escape("DFFF")
    let expected = replacement + escape("D801") + escape("DFFE") + replacement
    #expect(replaced(input) == expected)
  }

  @Test func keepsSurrogatePairsAndOtherEscapes() {
    let pair = escape("D83D") + escape("DCA9")
    #expect(replaced(pair) == pair)
    let others = escape("00e9") + "\\n\\\"\\/"
    #expect(replaced(others) == others)
  }

  @Test func doesNotMistakeAnEscapedBackslashForAnEscape() {
    let escapedBackslash = "\\\\"
    #expect(replaced(escapedBackslash + "uD800") == escapedBackslash + "uD800")
    #expect(replaced(escapedBackslash + escape("D800")) == escapedBackslash + replacement)
  }
}

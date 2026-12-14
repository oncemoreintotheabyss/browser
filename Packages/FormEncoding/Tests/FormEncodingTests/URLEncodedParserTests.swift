import FormEncoding
import Testing

/// The URL Standard's `application/x-www-form-urlencoded` parser, through
/// `URLSearchParams`.
struct URLEncodedParserTests {
  private func pairs(_ input: String) -> [[String]] {
    URLSearchParams(input).list.map { [$0.name, $0.value] }
  }

  @Test func splitsOnAmpersandAndTheFirstEqualsSign() {
    #expect(pairs("a=b&c==d&e") == [["a", "b"], ["c", "=d"], ["e", ""]])
  }

  @Test func skipsEmptySequences() {
    #expect(pairs("&&a=b&&") == [["a", "b"]])
  }

  @Test func plusIsASpaceButAnEncodedPlusIsAPlus() {
    #expect(pairs("a+b=c%2Bd") == [["a b", "c+d"]])
  }

  @Test func percentDecodesBytesAndReplacesInvalidUTF8() {
    #expect(pairs("%61=%E2%8E%84&%C2x=%") == [["a", "\u{2384}"], ["\u{FFFD}x", "%"]])
  }

  @Test func removesOneLeadingQuestionMark() {
    #expect(pairs("??a=b") == [["?a", "b"]])
  }

  @Test func bytesAreParsedWithNoQuestionMarkRemoved() {
    let params = URLSearchParams(urlEncoded: Array("?a=b".utf8))

    #expect(params.list.map { [$0.name, $0.value] } == [["?a", "b"]])
  }

  @Test func bytesAreDecodedAsUTF8OnlyAfterPercentDecoding() {
    let params = URLSearchParams(urlEncoded: [0xE2, 0x25, 0x38, 0x32, 0x25, 0x41, 0x43, 0x3D, 0xFF])

    #expect(params.list.map { [$0.name, $0.value] } == [["\u{20AC}", "\u{FFFD}"]])
  }

  @Test func namesAreComparedByCodePointNotCanonicalEquivalence() {
    var params = URLSearchParams("e\u{301}=1&\u{E9}=2")
    params.delete(name: "\u{E9}")

    #expect(params.get("e\u{301}") == "1")
    #expect(params.size == 1)
  }
}

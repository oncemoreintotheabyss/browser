import Intl
import Testing

@Suite struct SegmenterTests {
  func pieces(_ text: String, _ granularity: SegmenterGranularity) -> [String] {
    let units = Array(text.utf16)
    let segmenter = Segmenter(locale: "en", granularity: granularity)
    return segmenter.segments(of: units).map { segment in
      String(decoding: units[segment.start..<segment.end], as: UTF16.self)
    }
  }

  @Test func graphemesKeepClustersTogether() {
    #expect(pieces("e\u{301}👨‍👩‍👧!", .grapheme) == ["e\u{301}", "👨‍👩‍👧", "!"])
  }

  @Test func aLoneSurrogateIsAGraphemeOfItsOwn() {
    let units: [UInt16] = [0x61, 0xD800, 0x62]
    let segments = Segmenter(locale: "en", granularity: .grapheme).segments(of: units)
    #expect(segments.map(\.end) == [1, 2, 3])
  }

  @Test func wordsAndTheTextBetweenThemCoverTheString() {
    #expect(pieces("Hello, world!", .word) == ["Hello", ",", " ", "world", "!"])
  }

  @Test func onlyWordsAreWordLike() {
    let units = Array("Hi, 42 ok".utf16)
    let segments = Segmenter(locale: "en", granularity: .word).segments(of: units)
    #expect(segments.map(\.isWordLike) == [true, false, false, true, false, true])
  }

  @Test func sentencesKeepTheirTrailingSpaces() {
    #expect(pieces("Hello there. How are you?", .sentence) == ["Hello there. ", "How are you?"])
  }

  @Test func anEmptyStringHasNoSegments() {
    #expect(Segmenter(locale: "en", granularity: .word).segments(of: []).isEmpty)
  }
}

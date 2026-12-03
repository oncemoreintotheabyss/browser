import Testing
import TextEncoding

@Suite struct StreamingDecoderTests {
  @Test func errorModeDefaultsToReplacement() {
    let decoder = StreamingDecoder(encoding: .utf8)
    #expect(decoder.encoding == .utf8)
    #expect(decoder.errorMode == .replacement)
  }

  @Test func aSequenceSplitAcrossChunksIsDecodedOnce() throws {
    var decoder = StreamingDecoder(encoding: .utf8)
    #expect(try decoder.decode([0xE2, 0x82]).isEmpty)
    #expect(try decoder.decode([0xAC], flush: true) == "\u{20AC}")
  }

  @Test func withoutFlushAnIncompleteSequenceWaits() throws {
    var decoder = StreamingDecoder(encoding: .utf8)
    #expect(try decoder.decode([0x41, 0xF0, 0x9F]) == "A")
    #expect(try decoder.decode([UInt8]()).isEmpty)
  }

  @Test func flushTurnsAnIncompleteSequenceIntoOneReplacementCharacter() throws {
    var decoder = StreamingDecoder(encoding: .utf8)
    #expect(try decoder.decode([0xF0, 0x9F]).isEmpty)
    #expect(try decoder.decode([UInt8](), flush: true) == "\u{FFFD}")
  }

  @Test func theDecoderStartsOverAfterFlush() throws {
    var decoder = StreamingDecoder(encoding: .utf8)
    #expect(try decoder.decode([0xF0], flush: true) == "\u{FFFD}")
    #expect(try decoder.decode([0x9F, 0x92, 0xA9], flush: true) == "\u{FFFD}\u{FFFD}\u{FFFD}")
  }

  @Test func byteOrderMarksAreNotRemoved() throws {
    var decoder = StreamingDecoder(encoding: .utf8)
    #expect(try decoder.decode([0xEF, 0xBB, 0xBF, 0x41], flush: true) == "\u{FEFF}A")
  }

  @Test func theReplacementDecoderEmitsOneErrorForTheWholeStream() throws {
    var decoder = StreamingDecoder(encoding: .replacement)
    #expect(try decoder.decode([0x41, 0x42]) == "\u{FFFD}")
    #expect(try decoder.decode([0x43]).isEmpty)
    #expect(try decoder.decode([0x44], flush: true).isEmpty)
    #expect(try decoder.decode([0x45], flush: true) == "\u{FFFD}")
  }

  @Test func fatalModeThrowsOnMalformedInput() {
    var decoder = StreamingDecoder(encoding: .utf8, errorMode: .fatal)
    let failure = #expect(throws: DecodingFailure.self) {
      try decoder.decode([0x41, 0xFF, 0x42])
    }
    #expect(failure?.encoding == .utf8)
  }

  @Test func fatalModeThrowsOnAnIncompleteSequenceAtFlush() throws {
    var decoder = StreamingDecoder(encoding: .utf8, errorMode: .fatal)
    #expect(try decoder.decode([0xE2, 0x82]).isEmpty)
    #expect(throws: DecodingFailure.self) {
      try decoder.decode([UInt8](), flush: true)
    }
  }

  @Test func theDecoderStartsOverAfterAFatalError() throws {
    var decoder = StreamingDecoder(encoding: .utf8, errorMode: .fatal)
    // 0x41 cannot continue 0xE2; the decoder restores it to read it again,
    // and a fatal error has to drop it along with the rest of the input.
    #expect(throws: DecodingFailure.self) {
      try decoder.decode([0xE2, 0x41])
    }
    #expect(try decoder.decode([0x42], flush: true) == "B")
  }
}

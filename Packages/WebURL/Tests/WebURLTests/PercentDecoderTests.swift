import Testing

@testable import WebURL

@Suite struct PercentDecoderTests {
  private let decoder = PercentDecoder()

  // The examples from the standard's table of percent-encode operations.
  @Test func standardExamples() {
    #expect(decoder.decode(Array("%25%s%1G".utf8)) == Array("%%s%1G".utf8))
    #expect(decoder.decode("\u{203D}%25%2E") == [0xE2, 0x80, 0xBD, 0x25, 0x2E])
  }

  @Test func decodesBothHexCases() {
    #expect(decoder.decode("%4a%4A%ff") == [0x4A, 0x4A, 0xFF])
  }

  @Test func keepsIncompleteSequences() {
    #expect(decoder.decode("%") == [0x25])
    #expect(decoder.decode("%4") == [0x25, 0x34])
    #expect(decoder.decode("a%") == [0x61, 0x25])
    #expect(decoder.decode("%%41") == [0x25, 0x41])
  }
}

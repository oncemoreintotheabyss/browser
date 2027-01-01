import DocumentEncodings
import ScriptEngineInterface
import Testing

/// A page's `TextDecoder` and `TextEncoder`, over this package's encodings.
@Suite struct PageEncodingsTests {
  private let encodings = PageEncodings()

  @Test func aDecoderIsMadeByItsLabel() throws {
    var decoder = try #require(
      encodings.makeDecoder(label: "latin1", fatal: false, ignoreBOM: false))
    #expect(decoder.encoding == "windows-1252")
    #expect(decoder.decode([0xE9], stream: false) == "é")
    #expect(encodings.makeDecoder(label: "nonsense", fatal: false, ignoreBOM: false) == nil)
  }

  @Test func aFatalDecoderFails() throws {
    var decoder = try #require(encodings.makeDecoder(label: "utf-8", fatal: true, ignoreBOM: false))
    #expect(decoder.decode([0xFF], stream: false) == nil)
  }

  @Test func bodiesDecodeWithAFallbackAndEncodeAsUTF8() {
    #expect(encodings.decode([0xE9], fallbackLabel: "windows-1252") == "é")
    #expect(encodings.utf8Encode("é") == [0xC3, 0xA9])
  }
}

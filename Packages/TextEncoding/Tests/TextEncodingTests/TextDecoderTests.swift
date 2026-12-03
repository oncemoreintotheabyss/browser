import Testing
import TextEncoding

/// What web-platform-tests checks about `TextDecoder`'s attributes and
/// constructor (`api-basics`, `textdecoder-fatal`, `textdecoder-ignorebom`),
/// which are about the object rather than about decoding.
@Suite struct TextDecoderTests {
  @Test func defaultEncodingIsUTF8() throws {
    let decoder = try #require(TextDecoder())
    #expect(decoder.encoding == .utf8)
    #expect(decoder.encoding.name.lowercased() == "utf-8")
  }

  @Test func fatalDefaultsToFalseAndCanBeSet() throws {
    #expect(try #require(TextDecoder()).fatal == false)
    #expect(try #require(TextDecoder(label: "utf-8", fatal: true)).fatal == true)
  }

  @Test func ignoreBOMDefaultsToFalseAndCanBeSet() throws {
    #expect(try #require(TextDecoder()).ignoreBOM == false)
    #expect(try #require(TextDecoder(label: "utf-8", ignoreBOM: true)).ignoreBOM == true)
  }

  @Test func unknownLabelsAreRejected() {
    #expect(TextDecoder(label: "utf-7") == nil)
    #expect(TextDecoder(label: "") == nil)
  }

  @Test func theReplacementEncodingIsRejected() {
    #expect(TextDecoder(label: "replacement") == nil)
    #expect(TextDecoder(label: "iso-2022-kr") == nil)
  }

  @Test func decodeWithNoArgumentsEndsTheStream() throws {
    var decoder = try #require(TextDecoder())
    #expect(try decoder.decode([0xE2, 0x82], stream: true).isEmpty)
    #expect(try decoder.decode() == "\u{FFFD}")
  }

  @Test func aBOMSplitAcrossChunksIsStillRemoved() throws {
    var decoder = try #require(TextDecoder())
    #expect(try decoder.decode([0xEF, 0xBB], stream: true).isEmpty)
    #expect(try decoder.decode([0xBF, 0x41], stream: true) == "A")
    #expect(try decoder.decode([0xEF, 0xBB, 0xBF]) == "\u{FEFF}")
  }
}

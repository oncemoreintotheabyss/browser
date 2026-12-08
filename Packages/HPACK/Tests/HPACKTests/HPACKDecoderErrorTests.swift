import HPACK
import Testing

/// Blocks a decoder must refuse (RFC 7541 sections 4.2, 5.1, 5.2, 6), each a few octets.
@Suite struct HPACKDecoderErrorTests {
  static func decode(_ block: [UInt8], tableSizeLimit: Int = 4096) throws(HPACKError) {
    var decoder = HPACKDecoder(maximumTableSize: tableSizeLimit)
    _ = try decoder.decode(block)
  }

  @Test func indexZeroIsInvalid() {
    #expect(throws: HPACKError.invalidIndex(0)) { try Self.decode([0x80]) }
  }

  @Test func anIndexPastTheTablesIsInvalid() {
    #expect(throws: HPACKError.invalidIndex(62)) { try Self.decode([0xBE]) }
  }

  @Test func aBlockCutShortIsTruncated() {
    // A literal whose value says 5 octets and has 2.
    #expect(throws: HPACKError.truncated) { try Self.decode([0x04, 0x01, 0x61, 0x05, 0x62, 0x63]) }
    // An integer whose continuation never ends.
    #expect(throws: HPACKError.truncated) { try Self.decode([0xFF, 0x80]) }
  }

  @Test func aHugeIntegerOverflows() {
    #expect(throws: HPACKError.integerOverflow) {
      try Self.decode([0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0x7F])
    }
  }

  @Test func aTableSizeUpdateMustFitTheLimitAndComeFirst() {
    #expect(throws: HPACKError.tableSizeUpdateTooLarge(4097)) {
      try Self.decode([0x3F, 0xE2, 0x1F])
    }
    #expect(throws: HPACKError.tableSizeUpdateNotAtStart) { try Self.decode([0x82, 0x20]) }
  }

  @Test func huffmanPaddingMustBeShortAndAllOnes() {
    // "a" is 00011 (5 bits): padded with 3 ones is 0x1F, with zeros 0x18, and a whole octet
    // of ones after it is 8 bits of padding.
    #expect(throws: Never.self) { try Self.decode([0x00, 0x81, 0x1F, 0x00]) }
    #expect(throws: HPACKError.invalidHuffmanCode) { try Self.decode([0x00, 0x81, 0x18, 0x00]) }
    #expect(throws: HPACKError.invalidHuffmanCode) {
      try Self.decode([0x00, 0x82, 0x1F, 0xFF, 0x00])
    }
  }

  @Test func aNeverIndexedFieldStaysSensitiveAndOutOfTheTable() throws {
    var decoder = HPACKDecoder()
    // C.2.3: never indexed, "password: secret".
    let block: [UInt8] = [0x10, 0x08] + Array("password".utf8) + [0x06] + Array("secret".utf8)
    let fields = try decoder.decode(block)
    #expect(fields == [HPACKHeaderField(name: "password", value: "secret", isSensitive: true)])
    #expect(decoder.tableSize == 0)
  }
}

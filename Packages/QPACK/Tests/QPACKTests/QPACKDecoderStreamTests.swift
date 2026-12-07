import HPACK
import QPACK
import Testing

/// What the decoder tells the encoder (RFC 9204 section 4.4), and the limits it keeps.
@Suite struct QPACKDecoderStreamTests {
  /// Set Dynamic Table Capacity 220, then Insert With Literal Name "a: b".
  static let insert: [UInt8] = [0x3F, 0xBD, 0x01, 0x41, 0x61, 0x01, 0x62]
  /// A field section on stream 4 that refers to that entry: Required Insert Count 1 (encoded
  /// 2), Base 1, indexed dynamic entry 0.
  static let section: [UInt8] = [0x02, 0x00, 0x80]

  @Test func insertsAreAcknowledgedWithAnIncrement() throws {
    var decoder = QPACKDecoder(maximumTableCapacity: 220)
    _ = try decoder.receiveEncoderStream(Self.insert)
    #expect(decoder.takeDecoderStreamInstructions() == [0x01])
    #expect(decoder.takeDecoderStreamInstructions().isEmpty)
  }

  @Test func aSectionThatUsedTheTableIsAcknowledged() throws {
    var decoder = QPACKDecoder(maximumTableCapacity: 220)
    _ = try decoder.receiveEncoderStream(Self.insert)
    _ = decoder.takeDecoderStreamInstructions()
    #expect(
      try decoder.decode(Self.section, streamID: 4) == [HPACKHeaderField(name: "a", value: "b")])
    #expect(decoder.takeDecoderStreamInstructions() == [0x84])
  }

  @Test func aBlockedSectionIsDecodedOnceItsEntryArrives() throws {
    var decoder = QPACKDecoder(maximumTableCapacity: 220, maximumBlockedStreams: 1)
    #expect(try decoder.decode(Self.section, streamID: 4) == nil)
    let decoded = try decoder.receiveEncoderStream(Self.insert)
    #expect(
      decoded == [
        QPACKDecodedSection(streamID: 4, fields: [HPACKHeaderField(name: "a", value: "b")])
      ])
  }

  @Test func tooManyBlockedStreamsIsAnError() {
    var decoder = QPACKDecoder(maximumTableCapacity: 220, maximumBlockedStreams: 0)
    #expect(throws: QPACKError.self) { try decoder.decode(Self.section, streamID: 4) }
  }

  @Test func anInstructionSplitAnywhereIsCarriedOut() throws {
    var decoder = QPACKDecoder(maximumTableCapacity: 220)
    for byte in Self.insert { _ = try decoder.receiveEncoderStream([byte]) }
    #expect(decoder.insertCount == 1)
  }

  @Test func aCapacityAboveTheLimitIsAnEncoderStreamError() {
    var decoder = QPACKDecoder(maximumTableCapacity: 100)
    #expect(throws: QPACKError.encoderStreamError("a capacity of 220")) {
      try decoder.receiveEncoderStream(Self.insert)
    }
  }

  @Test func aCancelledStreamIsReported() throws {
    var decoder = QPACKDecoder(maximumTableCapacity: 220, maximumBlockedStreams: 1)
    _ = try decoder.decode(Self.section, streamID: 4)
    decoder.cancel(streamID: 4)
    #expect(decoder.takeDecoderStreamInstructions() == [0x44])
    #expect(try decoder.receiveEncoderStream(Self.insert).isEmpty)
  }
}

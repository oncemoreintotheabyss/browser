import Testing
import TextEncoding

/// ISO-2022-JP against the standard's index file.
@Suite struct ISO2022JPDecoderTests {
  private static func decode(_ bytes: [UInt8]) -> [UInt32]? {
    var decoder = StreamingDecoder(encoding: .iso2022JP, errorMode: .fatal)
    let output = try? decoder.decode(bytes, flush: true)
    return output?.unicodeScalars.map(\.value)
  }

  /// ESC $ B, the two bytes of a pointer below 94 × 94, and ESC ( B.
  private static func bytes(pointer: Int) -> [UInt8] {
    [0x1B, 0x24, 0x42, UInt8(pointer / 94 + 0x21), UInt8(pointer % 94 + 0x21), 0x1B, 0x28, 0x42]
  }

  @Test func everyReachablePointerOfJIS0208Decodes() throws {
    let entries = try SpecIndex(name: "jis0208").entries.filter { $0.pointer < 94 * 94 }
    #expect(entries.count > 7000)
    let mismatches = entries.filter {
      Self.decode(Self.bytes(pointer: $0.pointer)) != [$0.codePoint]
    }
    #expect(mismatches.map(\.pointer).isEmpty)
  }

  @Test func pointersTheIndexDoesNotHaveAreErrors() throws {
    let index = try SpecIndex(name: "jis0208").codePoints
    let mismatches = (0..<(94 * 94)).filter {
      index[$0] == nil && Self.decode(Self.bytes(pointer: $0)) != nil
    }
    #expect(mismatches.isEmpty)
  }

  @Test func katakanaState() {
    for byte in UInt8(0x21)...0x5F {
      #expect(Self.decode([0x1B, 0x28, 0x49, byte]) == [0xFF61 - 0x21 + UInt32(byte)])
    }
    #expect(Self.decode([0x1B, 0x28, 0x49, 0x20]) == nil)
    #expect(Self.decode([0x1B, 0x28, 0x49, 0x60]) == nil)
  }

  @Test func romanStateDiffersFromASCIIInTwoBytes() {
    for byte in UInt8(0x00)...0x7F where ![0x0E, 0x0F, 0x1B].contains(byte) {
      #expect(Self.decode([byte]) == [UInt32(byte)])
      var expected = UInt32(byte)
      if byte == 0x5C { expected = 0xA5 }
      if byte == 0x7E { expected = 0x203E }
      #expect(Self.decode([0x1B, 0x28, 0x4A, byte]) == [expected])
    }
  }

  @Test func bytesAbove0x7FAreErrorsInEveryState() {
    #expect(Encoding.iso2022JP.decode([0x80, 0xFF]) == "\u{FFFD}\u{FFFD}")
    #expect(Encoding.iso2022JP.decode([0x1B, 0x28, 0x4A, 0xA5]) == "\u{FFFD}")
    #expect(Encoding.iso2022JP.decode([0x1B, 0x28, 0x49, 0xB1]) == "\u{FFFD}")
    #expect(Encoding.iso2022JP.decode([0x1B, 0x24, 0x42, 0xB0, 0xA1]) == "\u{FFFD}\u{FFFD}")
  }

  @Test func everySplitDecodesTheSame() throws {
    let bytes: [UInt8] = [
      0x41, 0x1B, 0x24, 0x42, 0x30, 0x21, 0x1B, 0x28, 0x4A, 0x5C, 0x1B, 0x28, 0x49, 0x31,
      0x1B, 0x28, 0x42, 0x1B, 0x28, 0x42, 0x42, 0x1B, 0x24, 0x40, 0x30, 0x1B,
    ]
    let whole = Encoding.iso2022JP.decode(bytes)
    #expect(whole == "A\u{4E9C}\u{A5}\u{FF71}\u{FFFD}B\u{FFFD}\u{FFFD}")
    for split in 0...bytes.count {
      var decoder = StreamingDecoder(encoding: .iso2022JP)
      var output = try decoder.decode(bytes[..<split])
      output += try decoder.decode(bytes[split...], flush: true)
      #expect(output == whole, "split at \(split)")
    }
  }
}

import Testing
import TextEncoding

/// Shift_JIS against the standard's index file.
@Suite struct ShiftJISDecoderTests {
  private static func decode(_ bytes: [UInt8]) -> [UInt32]? {
    var decoder = StreamingDecoder(encoding: .shiftJIS, errorMode: .fatal)
    let output = try? decoder.decode(bytes, flush: true)
    return output?.unicodeScalars.map(\.value)
  }

  private static func bytes(pointer: Int) -> [UInt8] {
    let lead = pointer / 188
    let leadOffset = lead < 0x1F ? 0x81 : 0xC1
    let trail = pointer % 188
    let offset = trail < 0x3F ? 0x40 : 0x41
    return [UInt8(lead + leadOffset), UInt8(trail + offset)]
  }

  /// The pointers Windows leaves to end-user-defined characters.
  static let endUserDefinedPointers = 8836...10715

  @Test func everyPointerOfJIS0208Decodes() throws {
    let entries = try SpecIndex(name: "jis0208").entries
    #expect(entries.count == 7724)
    #expect(!entries.contains { Self.endUserDefinedPointers.contains($0.pointer) })
    let mismatches = entries.filter {
      Self.decode(Self.bytes(pointer: $0.pointer)) != [$0.codePoint]
    }
    #expect(mismatches.map(\.pointer).isEmpty)
  }

  @Test func endUserDefinedPointersDecodeToPrivateUseCodePoints() {
    for pointer in Self.endUserDefinedPointers {
      #expect(Self.decode(Self.bytes(pointer: pointer)) == [UInt32(0xE000 - 8836 + pointer)])
    }
    #expect(Self.decode([0xF0, 0x40]) == [0xE000])
    #expect(Self.decode([0xF9, 0xFC]) == [0xE757])
  }

  @Test func pointersTheIndexDoesNotHaveAreErrors() throws {
    let index = try SpecIndex(name: "jis0208").codePoints
    let lastPointer = (0xFC - 0xC1) * 188 + (0xFC - 0x41)
    let mismatches = (0...lastPointer).filter { pointer in
      index[pointer] == nil && !Self.endUserDefinedPointers.contains(pointer)
        && Self.decode(Self.bytes(pointer: pointer)) != nil
    }
    #expect(mismatches.isEmpty)
  }

  @Test func singleBytes() {
    for byte in UInt8(0x00)...0x80 {
      #expect(Self.decode([byte]) == [UInt32(byte)])
    }
    for byte in UInt8(0xA1)...0xDF {
      #expect(Self.decode([byte]) == [0xFF61 - 0xA1 + UInt32(byte)])
    }
    for byte in [UInt8(0xA0), 0xFD, 0xFE, 0xFF] {
      #expect(Self.decode([byte]) == nil)
    }
  }

  @Test func everySplitDecodesTheSame() throws {
    let bytes: [UInt8] = [0x41, 0x88, 0x9F, 0xB1, 0x5C, 0x7E, 0x81, 0x30, 0xF0, 0x40, 0xFF, 0x88]
    let whole = Encoding.shiftJIS.decode(bytes)
    #expect(whole == "A\u{4E9C}\u{FF71}\\~\u{FFFD}0\u{E000}\u{FFFD}\u{FFFD}")
    for split in 0...bytes.count {
      var decoder = StreamingDecoder(encoding: .shiftJIS)
      var output = try decoder.decode(bytes[..<split])
      output += try decoder.decode(bytes[split...], flush: true)
      #expect(output == whole, "split at \(split)")
    }
  }
}

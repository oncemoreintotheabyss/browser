import Testing
import TextEncoding

/// EUC-JP against the standard's index files.
@Suite struct EUCJPDecoderTests {
  private static func decode(_ bytes: [UInt8]) -> [UInt32]? {
    var decoder = StreamingDecoder(encoding: .eucJP, errorMode: .fatal)
    let output = try? decoder.decode(bytes, flush: true)
    return output?.unicodeScalars.map(\.value)
  }

  /// The two bytes of a pointer below 94 × 94.
  private static func bytes(pointer: Int) -> [UInt8] {
    [UInt8(pointer / 94 + 0xA1), UInt8(pointer % 94 + 0xA1)]
  }

  @Test func everyReachablePointerOfJIS0208Decodes() throws {
    let entries = try SpecIndex(name: "jis0208").entries.filter { $0.pointer < 94 * 94 }
    #expect(entries.count > 7000)
    let mismatches = entries.filter {
      Self.decode(Self.bytes(pointer: $0.pointer)) != [$0.codePoint]
    }
    #expect(mismatches.map(\.pointer).isEmpty)
  }

  @Test func everyPointerOfJIS0212DecodesAfter0x8F() throws {
    let entries = try SpecIndex(name: "jis0212").entries
    #expect(entries.count == 6067)
    let mismatches = entries.filter {
      Self.decode([0x8F] + Self.bytes(pointer: $0.pointer)) != [$0.codePoint]
    }
    #expect(mismatches.map(\.pointer).isEmpty)
  }

  @Test func pointersTheIndexesDoNotHaveAreErrors() throws {
    let jis0208 = try SpecIndex(name: "jis0208").codePoints
    let jis0212 = try SpecIndex(name: "jis0212").codePoints
    var mismatches: [Int] = []
    for pointer in 0..<(94 * 94) {
      if jis0208[pointer] == nil, Self.decode(Self.bytes(pointer: pointer)) != nil {
        mismatches.append(pointer)
      }
      if jis0212[pointer] == nil, Self.decode([0x8F] + Self.bytes(pointer: pointer)) != nil {
        mismatches.append(pointer)
      }
    }
    #expect(mismatches.isEmpty)
  }

  @Test func halfWidthKatakanaAfter0x8E() {
    for byte in UInt8(0xA1)...0xDF {
      #expect(Self.decode([0x8E, byte]) == [0xFF61 - 0xA1 + UInt32(byte)])
    }
    #expect(Self.decode([0x8E, 0xA0]) == nil)
    #expect(Self.decode([0x8E, 0xE0]) == nil)
  }

  @Test func everySplitDecodesTheSame() throws {
    let bytes: [UInt8] = [0x41, 0xB0, 0xA1, 0x8E, 0xB1, 0x8F, 0xA2, 0xAF, 0x8F, 0xA2, 0x20, 0x8F]
    let whole = Encoding.eucJP.decode(bytes)
    #expect(whole == "A\u{4E9C}\u{FF71}\u{2D8}\u{FFFD} \u{FFFD}")
    for split in 0...bytes.count {
      var decoder = StreamingDecoder(encoding: .eucJP)
      var output = try decoder.decode(bytes[..<split])
      output += try decoder.decode(bytes[split...], flush: true)
      #expect(output == whole, "split at \(split)")
    }
  }
}

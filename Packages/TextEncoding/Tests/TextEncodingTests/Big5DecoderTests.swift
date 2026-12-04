import Testing
import TextEncoding

/// Big5 against the standard's index file.
@Suite struct Big5DecoderTests {
  /// The pointers that decode to two code points, which the index cannot express.
  static let twoCodePointPointers: [Int: [UInt32]] = [
    1133: [0x00CA, 0x0304],
    1135: [0x00CA, 0x030C],
    1164: [0x00EA, 0x0304],
    1166: [0x00EA, 0x030C],
  ]

  private static func bytes(pointer: Int) -> [UInt8] {
    let trail = pointer % 157
    let offset = trail < 0x3F ? 0x40 : 0x62
    return [UInt8(pointer / 157 + 0x81), UInt8(trail + offset)]
  }

  private static func decode(pointer: Int) -> [UInt32]? {
    var decoder = StreamingDecoder(encoding: .big5, errorMode: .fatal)
    let output = try? decoder.decode(bytes(pointer: pointer), flush: true)
    return output?.unicodeScalars.map(\.value)
  }

  @Test func everyPointerOfTheIndexDecodes() throws {
    let entries = try SpecIndex(name: "big5").entries
    #expect(entries.count == 18590)
    var mismatches: [Int] = []
    for entry in entries {
      let expected = Self.twoCodePointPointers[entry.pointer] ?? [entry.codePoint]
      if Self.decode(pointer: entry.pointer) != expected { mismatches.append(entry.pointer) }
    }
    #expect(mismatches.isEmpty)
  }

  @Test func pointersTheIndexDoesNotHaveAreErrors() throws {
    let index = try SpecIndex(name: "big5").codePoints
    let lastPointer = (0xFE - 0x81) * 157 + (0xFE - 0x62)
    var mismatches: [Int] = []
    for pointer in 0...lastPointer where index[pointer] == nil {
      let expected = Self.twoCodePointPointers[pointer]
      if Self.decode(pointer: pointer) != expected { mismatches.append(pointer) }
    }
    #expect(mismatches.isEmpty)
  }

  @Test func theFourTwoCodePointSequences() throws {
    #expect(Encoding.big5.decode([0x88, 0x62]) == "\u{CA}\u{304}")
    #expect(Encoding.big5.decode([0x88, 0x64]) == "\u{CA}\u{30C}")
    #expect(Encoding.big5.decode([0x88, 0xA3]) == "\u{EA}\u{304}")
    #expect(Encoding.big5.decode([0x88, 0xA5]) == "\u{EA}\u{30C}")
  }

  @Test func everySplitDecodesTheSame() throws {
    let bytes: [UInt8] = [0x41, 0xA4, 0x40, 0x88, 0x62, 0x87, 0x40, 0x81, 0x40, 0xFF, 0xA4]
    let whole = Encoding.big5.decode(bytes)
    #expect(whole == "A\u{4E00}\u{CA}\u{304}\u{43F0}\u{FFFD}@\u{FFFD}\u{FFFD}")
    for split in 0...bytes.count {
      var decoder = StreamingDecoder(encoding: .big5)
      var output = try decoder.decode(bytes[..<split])
      output += try decoder.decode(bytes[split...], flush: true)
      #expect(output == whole, "split at \(split)")
    }
  }
}

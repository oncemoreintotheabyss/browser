import Testing
import TextEncoding

/// gb18030 and GBK against the standard's index files.
@Suite struct GB18030DecoderTests {
  @Test(arguments: [Encoding.gb18030, Encoding.gbk])
  func everyPointerOfTheIndexDecodes(encoding: Encoding) throws {
    var mismatches: [Int] = []
    let entries = try SpecIndex(name: "gb18030").entries
    #expect(entries.count == 23940)
    for entry in entries {
      let lead = UInt8(entry.pointer / 190 + 0x81)
      let trail = entry.pointer % 190
      let offset = trail < 0x3F ? 0x40 : 0x41
      var decoder = StreamingDecoder(encoding: encoding, errorMode: .fatal)
      let output = try? decoder.decode([lead, UInt8(trail + offset)], flush: true)
      if output?.unicodeScalars.map(\.value) != [entry.codePoint] {
        mismatches.append(entry.pointer)
      }
    }
    #expect(mismatches.isEmpty)
  }

  @Test(arguments: [Encoding.gb18030, Encoding.gbk])
  func everyRangeStartsAndEndsWhereTheRangesIndexSays(encoding: Encoding) throws {
    let entries = try SpecIndex(name: "gb18030-ranges").entries
    #expect(entries.count == 207)
    var mismatches: [Int] = []
    for (position, entry) in entries.enumerated() {
      if Self.decode(pointer: entry.pointer, encoding: encoding) != entry.codePoint {
        mismatches.append(entry.pointer)
      }
      // The last pointer of a range continues counting from its first.
      guard position + 1 < entries.count else { continue }
      let lastPointer = entries[position + 1].pointer - 1
      // Pointers 39420 to 188999 have no code point, and 7457 is special-cased.
      guard lastPointer <= 39419, lastPointer != 7457, entry.pointer != 7457 else { continue }
      let expected = entry.codePoint + UInt32(lastPointer - entry.pointer)
      if Self.decode(pointer: lastPointer, encoding: encoding) != expected {
        mismatches.append(lastPointer)
      }
    }
    #expect(mismatches.isEmpty)
  }

  /// Decodes the four-byte sequence for a pointer; `nil` when it is an error.
  private static func decode(pointer: Int, encoding: Encoding) -> UInt32? {
    let bytes: [UInt8] = [
      UInt8(pointer / 12600 + 0x81),
      UInt8(pointer % 12600 / 1260 + 0x30),
      UInt8(pointer % 1260 / 10 + 0x81),
      UInt8(pointer % 10 + 0x30),
    ]
    var decoder = StreamingDecoder(encoding: encoding, errorMode: .fatal)
    let output = try? decoder.decode(bytes, flush: true)
    guard let scalars = output?.unicodeScalars, scalars.count == 1 else { return nil }
    return scalars.first?.value
  }

  @Test func everySplitOfAFourByteSequenceDecodesTheSame() throws {
    let bytes: [UInt8] = [0x41, 0x81, 0x30, 0x81, 0x30, 0x90, 0x30, 0x81, 0x30, 0x81, 0x40, 0x80]
    let whole = Encoding.gb18030.decode(bytes)
    #expect(whole == "A\u{80}\u{10000}\u{4E02}\u{20AC}")
    for split in 0...bytes.count {
      var decoder = StreamingDecoder(encoding: .gb18030)
      var output = try decoder.decode(bytes[..<split])
      output += try decoder.decode(bytes[split...], flush: true)
      #expect(output == whole, "split at \(split)")
    }
  }
}

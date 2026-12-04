import Testing
import TextEncoding

/// EUC-KR against the standard's index file.
@Suite struct EUCKRDecoderTests {
  private static func decode(pointer: Int) -> [UInt32]? {
    let bytes = [UInt8(pointer / 190 + 0x81), UInt8(pointer % 190 + 0x41)]
    var decoder = StreamingDecoder(encoding: .eucKR, errorMode: .fatal)
    let output = try? decoder.decode(bytes, flush: true)
    return output?.unicodeScalars.map(\.value)
  }

  @Test func everyPointerOfTheIndexDecodes() throws {
    let entries = try SpecIndex(name: "euc-kr").entries
    #expect(entries.count == 17048)
    let mismatches = entries.filter { Self.decode(pointer: $0.pointer) != [$0.codePoint] }
    #expect(mismatches.map(\.pointer).isEmpty)
  }

  @Test func pointersTheIndexDoesNotHaveAreErrors() throws {
    let index = try SpecIndex(name: "euc-kr").codePoints
    let lastPointer = (0xFE - 0x81) * 190 + (0xFE - 0x41)
    let mismatches = (0...lastPointer).filter {
      index[$0] == nil && Self.decode(pointer: $0) != nil
    }
    #expect(mismatches.isEmpty)
  }

  @Test func everySplitDecodesTheSame() throws {
    let bytes: [UInt8] = [0x41, 0xB0, 0xA1, 0x81, 0x41, 0x81, 0x5B, 0xB0, 0x31, 0xFF, 0xB0]
    let whole = Encoding.eucKR.decode(bytes)
    #expect(whole == "A\u{AC00}\u{AC02}\u{FFFD}[\u{FFFD}1\u{FFFD}\u{FFFD}")
    for split in 0...bytes.count {
      var decoder = StreamingDecoder(encoding: .eucKR)
      var output = try decoder.decode(bytes[..<split])
      output += try decoder.decode(bytes[split...], flush: true)
      #expect(output == whole, "split at \(split)")
    }
  }
}

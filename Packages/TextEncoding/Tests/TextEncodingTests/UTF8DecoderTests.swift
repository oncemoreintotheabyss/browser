import Testing
import TextEncoding

/// The UTF-8 decoder against the Swift standard library, whose repair of
/// malformed UTF-8 follows the same "maximal subpart" practice as the standard.
@Suite struct UTF8DecoderTests {
  /// Bytes on both sides of every boundary the decoder knows about.
  static let interestingBytes: [UInt8] = [
    0x00, 0x41, 0x7F, 0x80, 0x8F, 0x90, 0x9F, 0xA0, 0xBF, 0xC0, 0xC1, 0xC2, 0xDF, 0xE0, 0xE1, 0xEC,
    0xED, 0xEE, 0xEF, 0xF0, 0xF1, 0xF3, 0xF4, 0xF5, 0xF7, 0xF8, 0xFB, 0xFC, 0xFD, 0xFE, 0xFF,
  ]

  @Test func everySequenceOfTwoBytesMatchesTheStandardLibrary() {
    var mismatches: [[UInt8]] = []
    for first in UInt8.min...UInt8.max {
      for second in UInt8.min...UInt8.max {
        let bytes = [first, second]
        // swiftlint:disable:next optional_data_string_conversion
        if Encoding.utf8DecodeWithoutBOM(bytes) != String(decoding: bytes, as: UTF8.self) {
          mismatches.append(bytes)
        }
      }
    }
    #expect(mismatches.isEmpty)
  }

  @Test func sequencesOfFourInterestingBytesMatchTheStandardLibrary() {
    var mismatches: [[UInt8]] = []
    let interesting = Self.interestingBytes
    for first in interesting {
      for second in interesting {
        for third in interesting {
          for fourth in interesting {
            let bytes = [first, second, third, fourth]
            // swiftlint:disable:next optional_data_string_conversion
            if Encoding.utf8DecodeWithoutBOM(bytes) != String(decoding: bytes, as: UTF8.self) {
              mismatches.append(bytes)
            }
          }
        }
      }
    }
    #expect(mismatches.isEmpty)
  }

  @Test func everyScalarValueRoundTrips() {
    var mismatches: [UInt32] = []
    for value in UInt32(0)...0x10FFFF {
      guard let scalar = Unicode.Scalar(value) else { continue }
      let string = String(scalar)
      if Encoding.utf8DecodeWithoutBOM(Encoding.utf8Encode(string)) != string {
        mismatches.append(value)
      }
    }
    #expect(mismatches.isEmpty)
  }

  @Test func splittingTheInputAnywhereDoesNotChangeTheOutput() throws {
    let interesting = Self.interestingBytes
    var mismatches: [[UInt8]] = []
    for first in interesting {
      for second in interesting {
        for third in interesting {
          let bytes = [first, second, third, 0x80]
          let whole = Encoding.utf8DecodeWithoutBOM(bytes)
          for split in 0...bytes.count {
            var decoder = StreamingDecoder(encoding: .utf8)
            var output = try decoder.decode(bytes[..<split])
            output += try decoder.decode(bytes[split...], flush: true)
            if output != whole { mismatches.append(bytes) }
          }
        }
      }
    }
    #expect(mismatches.isEmpty)
  }
}

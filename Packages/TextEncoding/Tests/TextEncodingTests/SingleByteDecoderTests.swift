import Testing
import TextEncoding

/// Every single-byte encoding against the standard's index file for it.
@Suite struct SingleByteDecoderTests {
  static let names: [String] = (try? SpecEncodings().singleByteNames) ?? []

  @Test func thereAreTwentyEightSingleByteEncodings() {
    #expect(Self.names.count == 28)
  }

  @Test(arguments: names)
  func everyByteDecodesAsTheIndexSays(name: String) throws {
    let encoding = try #require(Encoding(label: name))
    // ISO-8859-8-I has no index of its own; it uses the one of ISO-8859-8.
    let indexName = name == "ISO-8859-8-I" ? "iso-8859-8" : name.lowercased()
    let index = try SpecIndex(name: indexName).codePoints

    for byte in UInt8.min...UInt8.max {
      var expected: Unicode.Scalar? = Unicode.Scalar(byte)
      if byte >= 0x80 {
        expected = index[Int(byte) - 0x80].flatMap(Unicode.Scalar.init)
      }

      var replacing = StreamingDecoder(encoding: encoding)
      let replaced = try replacing.decode([byte], flush: true)
      #expect(replaced == String(expected ?? "\u{FFFD}"), "\(name) byte \(byte)")

      var fatal = StreamingDecoder(encoding: encoding, errorMode: .fatal)
      let strict = try? fatal.decode([byte], flush: true)
      #expect(strict == expected.map { String($0) }, "\(name) byte \(byte), fatal")
    }
  }

  @Test func bytesAreDecodedIndependentlyOfEachOther() throws {
    var decoder = StreamingDecoder(encoding: .windows1252)
    #expect(try decoder.decode([0x80]) == "\u{20AC}")
    #expect(try decoder.decode([0x41, 0x81, 0xFF], flush: true) == "A\u{81}\u{FF}")
  }
}

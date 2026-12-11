import Testing
import TextEncoding

/// The single-byte and EUC-KR encoders against the standard's index files:
/// each code point of an index encodes to its first pointer.
@Suite struct EncoderIndexTests {
  static let singleByteNames: [String] = (try? SpecEncodings().singleByteNames) ?? []

  /// Code point to its first pointer in the index.
  private static func firstPointers(_ index: SpecIndex) -> [UInt32: Int] {
    var pointers: [UInt32: Int] = [:]
    for entry in index.entries where pointers[entry.codePoint] == nil {
      pointers[entry.codePoint] = entry.pointer
    }
    return pointers
  }

  private static func encodeOrFail(_ scalar: Unicode.Scalar, as encoding: Encoding) -> [UInt8]? {
    var encoder = StreamingEncoder(encoding: encoding)
    var scalars = [scalar].makeIterator()
    var output: [UInt8] = []
    guard encoder.encodeOrFail(&scalars, into: &output) == nil else { return nil }
    return output
  }

  @Test(arguments: singleByteNames)
  func everySingleByteCodePointEncodesToItsFirstPointer(name: String) throws {
    let encoding = try #require(Encoding(label: name))
    // ISO-8859-8-I has no index of its own; it uses the one of ISO-8859-8.
    let indexName = name == "ISO-8859-8-I" ? "iso-8859-8" : name.lowercased()
    let pointers = Self.firstPointers(try SpecIndex(name: indexName))
    for (codePoint, pointer) in pointers {
      let scalar = try #require(Unicode.Scalar(codePoint))
      let expected = [UInt8(pointer + 0x80)]
      #expect(Self.encodeOrFail(scalar, as: encoding) == expected, "\(name) \(codePoint)")
    }
  }

  @Test(arguments: singleByteNames)
  func asciiEncodesToItselfInSingleByteEncodings(name: String) throws {
    let encoding = try #require(Encoding(label: name))
    for value in UInt8(0x00)...0x7F {
      #expect(Self.encodeOrFail(Unicode.Scalar(value), as: encoding) == [value], "\(name) \(value)")
    }
  }

  @Test func everyEUCKRCodePointEncodesToItsFirstPointer() throws {
    let pointers = Self.firstPointers(try SpecIndex(name: "euc-kr"))
    #expect(pointers.count == 17048)
    let mismatches = try pointers.filter { codePoint, pointer in
      let scalar = try #require(Unicode.Scalar(codePoint))
      let expected = [UInt8(pointer / 190 + 0x81), UInt8(pointer % 190 + 0x41)]
      return Self.encodeOrFail(scalar, as: .eucKR) != expected
    }
    #expect(mismatches.isEmpty)
  }

  @Test func codePointsEUCKRDoesNotHaveAreErrors() throws {
    let pointers = Self.firstPointers(try SpecIndex(name: "euc-kr"))
    let unmapped = (UInt32(0x80)...0xFFFF).filter { pointers[$0] == nil }
    let encoded = unmapped.compactMap(Unicode.Scalar.init).filter {
      Self.encodeOrFail($0, as: .eucKR) != nil
    }
    #expect(encoded.isEmpty)
  }
}

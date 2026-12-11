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

  @Test func everyJIS0208CodePointEncodesToItsFirstPointerInEUCJP() throws {
    let pointers = Self.firstPointers(try SpecIndex(name: "jis0208"))
    let mismatches = try pointers.filter { codePoint, pointer in
      let scalar = try #require(Unicode.Scalar(codePoint))
      let expected = [UInt8(pointer / 94 + 0xA1), UInt8(pointer % 94 + 0xA1)]
      return Self.encodeOrFail(scalar, as: .eucJP) != expected
    }
    #expect(mismatches.isEmpty)
  }

  @Test func shiftJISSkipsTheNECSelectedIBMExtensions() throws {
    let index = try SpecIndex(name: "jis0208")
    let entries = index.entries.filter { !(8272...8835).contains($0.pointer) }
    let pointers = Self.firstPointers(SpecIndex(entries: entries))
    let mismatches = try pointers.filter { codePoint, pointer in
      let scalar = try #require(Unicode.Scalar(codePoint))
      let lead = pointer / 188
      let trail = pointer % 188
      let expected = [
        UInt8(lead + (lead < 0x1F ? 0x81 : 0xC1)), UInt8(trail + (trail < 0x3F ? 0x40 : 0x41)),
      ]
      return Self.encodeOrFail(scalar, as: .shiftJIS) != expected
    }
    #expect(mismatches.isEmpty)
  }

  @Test func big5SkipsHKSCSAndPrefersTheLastPointerForSix() throws {
    let index = try SpecIndex(name: "big5")
    let entries = index.entries.filter { $0.pointer >= (0xA1 - 0x81) * 157 }
    var pointers = Self.firstPointers(SpecIndex(entries: entries))
    let preferringLast: Set<UInt32> = [0x2550, 0x255E, 0x2561, 0x256A, 0x5341, 0x5345]
    for entry in entries where preferringLast.contains(entry.codePoint) {
      pointers[entry.codePoint] = entry.pointer
    }
    let mismatches = try pointers.filter { codePoint, pointer in
      let scalar = try #require(Unicode.Scalar(codePoint))
      let trail = pointer % 157
      let expected = [UInt8(pointer / 157 + 0x81), UInt8(trail + (trail < 0x3F ? 0x40 : 0x62))]
      return Self.encodeOrFail(scalar, as: .big5) != expected
    }
    #expect(mismatches.isEmpty)
  }

  @Test(arguments: [Encoding.gb18030, .gbk])
  func everyGB18030CodePointEncodesToItsFirstPointer(encoding: Encoding) throws {
    let pointers = Self.firstPointers(try SpecIndex(name: "gb18030"))
    // U+E5E5 is an error, and 18 private-use code points keep their
    // GB18030-2005 bytes; the encoder handles both before the index, and
    // GBK's euro sign too.
    var handledFirst: Set<UInt32> = [
      0xE5E5, 0xE78D, 0xE78E, 0xE78F, 0xE790, 0xE791, 0xE792, 0xE793, 0xE794, 0xE795, 0xE796,
      0xE81E, 0xE826, 0xE82B, 0xE82C, 0xE832, 0xE843, 0xE854, 0xE864,
    ]
    if encoding == .gbk { handledFirst.insert(0x20AC) }
    let mismatches = try pointers.filter { codePoint, pointer in
      guard !handledFirst.contains(codePoint) else { return false }
      let scalar = try #require(Unicode.Scalar(codePoint))
      let trail = pointer % 190
      let expected = [UInt8(pointer / 190 + 0x81), UInt8(trail + (trail < 0x3F ? 0x40 : 0x41))]
      return Self.encodeOrFail(scalar, as: encoding) != expected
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

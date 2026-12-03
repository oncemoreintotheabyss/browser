import Testing

@testable import TextEncoding

@Suite struct EncodingTests {
  @Test func namesAreExactlyTheNamesInTheStandard() throws {
    let specNames = try SpecEncodings().entries.map(\.name).sorted()
    let names = Encoding.allCases.map(\.name).sorted()
    #expect(names == specNames)
  }

  @Test func outputEncodingIsUTF8ForEncodingsWithoutAnEncoder() {
    #expect(Encoding.replacement.outputEncoding == .utf8)
    #expect(Encoding.utf16BE.outputEncoding == .utf8)
    #expect(Encoding.utf16LE.outputEncoding == .utf8)
  }

  @Test func outputEncodingIsItselfForEveryOtherEncoding() {
    let withoutEncoder: Set<Encoding> = [.replacement, .utf16BE, .utf16LE]
    for encoding in Encoding.allCases where !withoutEncoder.contains(encoding) {
      #expect(encoding.outputEncoding == encoding)
    }
  }
}

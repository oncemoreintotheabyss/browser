import Testing

@testable import TextEncoding

@Suite struct BOMSniffTests {
  @Test func utf8() {
    #expect(Encoding.sniffBOM([0xEF, 0xBB, 0xBF]) == .utf8)
    #expect(Encoding.sniffBOM([0xEF, 0xBB, 0xBF, 0x41]) == .utf8)
  }

  @Test func utf16BE() {
    #expect(Encoding.sniffBOM([0xFE, 0xFF]) == .utf16BE)
    #expect(Encoding.sniffBOM([0xFE, 0xFF, 0x00, 0x41]) == .utf16BE)
  }

  @Test func utf16LE() {
    #expect(Encoding.sniffBOM([0xFF, 0xFE]) == .utf16LE)
    #expect(Encoding.sniffBOM([0xFF, 0xFE, 0x41, 0x00]) == .utf16LE)
  }

  @Test func utf32LEMarkIsSniffedAsUTF16LE() {
    #expect(Encoding.sniffBOM([0xFF, 0xFE, 0x00, 0x00]) == .utf16LE)
  }

  @Test func noMark() {
    #expect(Encoding.sniffBOM([UInt8]()) == nil)
    #expect(Encoding.sniffBOM([0x41, 0x42, 0x43]) == nil)
    #expect(Encoding.sniffBOM([0x00, 0x00, 0xFE, 0xFF]) == nil)
  }

  @Test func incompleteMark() {
    #expect(Encoding.sniffBOM([0xEF, 0xBB]) == nil)
    #expect(Encoding.sniffBOM([0xEF]) == nil)
    #expect(Encoding.sniffBOM([0xFE]) == nil)
    #expect(Encoding.sniffBOM([0xFF]) == nil)
  }

  @Test func markNotAtTheStart() {
    #expect(Encoding.sniffBOM([0x41, 0xEF, 0xBB, 0xBF]) == nil)
    #expect(Encoding.sniffBOM([0x41, 0xFE, 0xFF]) == nil)
  }
}

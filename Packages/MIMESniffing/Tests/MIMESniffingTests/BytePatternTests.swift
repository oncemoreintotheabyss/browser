import Testing

@testable import MIMESniffing

@Suite struct BytePatternTests {
  @Test func maskedBytesMatchAnything() {
    let pattern = BytePattern(pattern: [0x41, 0x00, 0x43], mask: [0xFF, 0x00, 0xFF])
    #expect(pattern.matches([0x41, 0x99, 0x43]))
    #expect(!pattern.matches([0x41, 0x99, 0x44]))
  }

  @Test func caseInsensitiveMask() {
    let pattern = BytePattern(pattern: Array("AB".utf8), mask: [0xDF, 0xDF])
    #expect(pattern.matches(Array("ab".utf8)))
    #expect(pattern.matches(Array("AB".utf8)))
  }

  @Test func leadingIgnoredBytesAreSkipped() {
    let pattern = BytePattern(
      pattern: Array("<?".utf8), mask: [0xFF, 0xFF], ignored: [0x20, 0x09])
    #expect(pattern.matches(Array("  \t<?xml".utf8)))
    #expect(!pattern.matches(Array("   <".utf8)))
  }

  @Test func inputShorterThanThePatternDoesNotMatch() {
    #expect(!BytePattern(exactly: [1, 2, 3]).matches([1, 2]))
  }
}

import Testing

@testable import WebURL

@Suite struct IPv4ParserTests {
  private let parser = IPv4Parser()

  private func serialized(_ input: String) -> String? {
    parser.parse(input)?.serialized
  }

  @Test func parsesDottedDecimal() {
    #expect(serialized("192.168.0.1") == "192.168.0.1")
    #expect(serialized("0.0.0.0") == "0.0.0.0")
    #expect(serialized("255.255.255.255") == "255.255.255.255")
  }

  @Test func parsesHexadecimalAndOctalParts() {
    #expect(serialized("0x7f.0.0.1") == "127.0.0.1")
    #expect(serialized("0X7F.1") == "127.0.0.1")
    #expect(serialized("0300.0250.0.01") == "192.168.0.1")
    #expect(serialized("0x") == "0.0.0.0")
  }

  @Test func lastPartFillsTheRemainingOctets() {
    #expect(serialized("2130706433") == "127.0.0.1")
    #expect(serialized("127.1") == "127.0.0.1")
    #expect(serialized("1.2.772") == "1.2.3.4")
    #expect(serialized("0xffffffff") == "255.255.255.255")
  }

  @Test func allowsOneTrailingDot() {
    #expect(serialized("1.2.3.4.") == "1.2.3.4")
    #expect(serialized("1.2.3.4..") == nil)
  }

  @Test func rejectsOutOfRangeParts() {
    #expect(serialized("256.0.0.1") == nil)
    #expect(serialized("1.2.3.256") == nil)
    #expect(serialized("4294967296") == nil)
    #expect(serialized("0x100000000") == nil)
    #expect(serialized("99999999999999999999999999") == nil)
    #expect(serialized("1.99999999999999999999999999") == nil)
  }

  @Test func rejectsMalformedInput() {
    #expect(serialized("") == nil)
    #expect(serialized("1.2.3.4.5") == nil)
    #expect(serialized("1..2") == nil)
    #expect(serialized("09") == nil)
    #expect(serialized("0xg") == nil)
    #expect(serialized("1.a") == nil)
  }

  @Test func endsInANumber() {
    #expect(parser.endsInANumber("1.2.3.4"))
    #expect(parser.endsInANumber("example.1"))
    #expect(parser.endsInANumber("example.0x1f."))
    #expect(parser.endsInANumber("example.0x"))
    #expect(parser.endsInANumber("example.09"))
    #expect(!parser.endsInANumber("example.com"))
    #expect(!parser.endsInANumber("1.2.3.com"))
    #expect(!parser.endsInANumber("example.0xg"))
    #expect(!parser.endsInANumber("1.."))
    #expect(!parser.endsInANumber("."))
  }

  @Test func serializesMostSignificantOctetFirst() {
    #expect(WebURL.IPv4Address(value: 0x0102_0304).serialized == "1.2.3.4")
  }
}

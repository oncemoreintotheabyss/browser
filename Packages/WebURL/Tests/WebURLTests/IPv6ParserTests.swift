import Testing

@testable import WebURL

@Suite struct IPv6ParserTests {
  private let parser = IPv6Parser()

  private func serialized(_ input: String) -> String? {
    parser.parse(input)?.serialized
  }

  @Test func parsesFullAddresses() {
    #expect(serialized("1:2:3:4:5:6:7:8") == "1:2:3:4:5:6:7:8")
    #expect(
      parser.parse("2001:0db8:85a3:0000:0000:8a2e:0370:7334")?.pieces
        == [0x2001, 0x0DB8, 0x85A3, 0, 0, 0x8A2E, 0x0370, 0x7334])
  }

  @Test func parsesCompressedAddresses() {
    #expect(serialized("::") == "::")
    #expect(serialized("::1") == "::1")
    #expect(serialized("1::") == "1::")
    #expect(serialized("2001:db8::8a2e:370:7334") == "2001:db8::8a2e:370:7334")
    #expect(parser.parse("1::8")?.pieces == [1, 0, 0, 0, 0, 0, 0, 8])
  }

  @Test func parsesEmbeddedIPv4() {
    #expect(serialized("::ffff:192.168.0.1") == "::ffff:c0a8:1")
    #expect(serialized("::127.0.0.1") == "::7f00:1")
    #expect(serialized("1:2:3:4:5:6:1.2.3.4") == "1:2:3:4:5:6:102:304")
  }

  @Test func serializesLowercaseWithoutLeadingZeros() {
    #expect(serialized("ABCD:0EF0::") == "abcd:ef0::")
  }

  @Test func compressesTheFirstLongestRunOfZeros() {
    #expect(serialized("1:0:0:2:0:0:0:3") == "1:0:0:2::3")
    #expect(serialized("1:0:0:2:3:0:0:4") == "1::2:3:0:0:4")
    #expect(serialized("1:0:2:3:4:5:6:7") == "1:0:2:3:4:5:6:7")
    #expect(serialized("0:0:0:0:0:0:0:0") == "::")
  }

  @Test func rejectsMalformedInput() {
    #expect(serialized("") == nil)
    #expect(serialized(":") == nil)
    #expect(serialized(":1") == nil)
    #expect(serialized("1:") == nil)
    #expect(serialized("1:2:3:4:5:6:7") == nil)
    #expect(serialized("1:2:3:4:5:6:7:8:9") == nil)
    #expect(serialized("1::2::3") == nil)
    #expect(serialized("12345::") == nil)
    #expect(serialized("g::") == nil)
    #expect(serialized("::1%eth0") == nil)
  }

  @Test func rejectsMalformedEmbeddedIPv4() {
    #expect(serialized("::1.2.3") == nil)
    #expect(serialized("::1.2.3.4.5") == nil)
    #expect(serialized("::256.0.0.1") == nil)
    #expect(serialized("::01.2.3.4") == nil)
    #expect(serialized("::.1.2.3") == nil)
    #expect(serialized("1:2:3:4:5:6:7:1.2.3.4") == nil)
    #expect(serialized("::1.2.3.4:5") == nil)
  }

  @Test func requiresEightPieces() {
    #expect(WebURL.IPv6Address(pieces: [1, 2, 3]) == nil)
    #expect(WebURL.IPv6Address(pieces: [0, 0, 0, 0, 0, 0, 0, 1])?.serialized == "::1")
  }
}

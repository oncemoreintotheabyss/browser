import Testing

@testable import WebURL

@Suite struct HostParserTests {
  private let parser = HostParser()

  private func special(_ input: String) -> WebURL.Host? {
    parser.parse(input, isOpaque: false)
  }

  private func opaque(_ input: String) -> WebURL.Host? {
    parser.parse(input, isOpaque: true)
  }

  @Test func lowercasesASCIIDomains() {
    #expect(special("EXAMPLE.com") == .domain("example.com"))
  }

  @Test func appliesIDNAToNonASCIIDomains() {
    #expect(special("\u{2615}.example") == .domain("xn--53h.example"))
    #expect(special("fa\u{DF}.de") == .domain("xn--fa-hia.de"))
    #expect(special("\u{FF27}o.com") == .domain("go.com"))
  }

  @Test func percentDecodesBeforeParsingADomain() {
    #expect(special("ex%41mple.com") == .domain("example.com"))
    #expect(special("%E2%98%95.example") == .domain("xn--53h.example"))
  }

  @Test func leavesASCIIPunycodeLabelsAlone() {
    #expect(special("xn--a") == .domain("xn--a"))
    #expect(special("xn--8i7caa") == .domain("xn--8i7caa"))
  }

  @Test func ignoresHyphenAndLengthRules() {
    #expect(special("-x.\u{DF}") == .domain("-x.xn--zca"))
    #expect(special("x..\u{DF}") == .domain("x..xn--zca"))
  }

  @Test func rejectsInvalidDomains() {
    #expect(special("a b") == nil)
    #expect(special("a%00b") == nil)
    #expect(special("%") == nil)
    #expect(special("\u{AD}") == nil)
    #expect(special("xn--a.\u{DF}") == nil)
    #expect(special("%FF.example") == nil)
  }

  @Test func parsesIPv4WhenTheDomainEndsInANumber() {
    #expect(special("127.0.0.1") == .ipv4(WebURL.IPv4Address(value: 0x7F00_0001)))
    #expect(special("0x7f.1") == .ipv4(WebURL.IPv4Address(value: 0x7F00_0001)))
    #expect(special("\u{FF11}.2.3.4") == .ipv4(WebURL.IPv4Address(value: 0x0102_0304)))
    #expect(special("example.1") == nil)
    #expect(special("1.2.3.4.5") == nil)
  }

  @Test func parsesIPv6InBrackets() {
    #expect(special("[::1]")?.serialized == "[::1]")
    #expect(opaque("[::1]")?.serialized == "[::1]")
    #expect(special("[::1") == nil)
    #expect(special("[") == nil)
    #expect(special("[]") == nil)
  }

  @Test func keepsOpaqueHostsAsWritten() {
    #expect(opaque("EXAMPLE.com") == .opaque("EXAMPLE.com"))
    #expect(opaque("a%41b") == .opaque("a%41b"))
    #expect(opaque("\u{E9}\u{7F}") == .opaque("%C3%A9%7F"))
    #expect(opaque("1.2.3.4") == .opaque("1.2.3.4"))
  }

  @Test func rejectsForbiddenHostCodePointsInOpaqueHosts() {
    #expect(opaque("a b") == nil)
    #expect(opaque("a^b") == nil)
    #expect(opaque("a|b") == nil)
  }

  @Test func emptyOpaqueHostIsTheEmptyHost() {
    #expect(opaque("") == .empty)
    #expect(WebURL.Host.empty.serialized.isEmpty)
  }
}

import Testing
import WebURL

/// `WebURL.Host(parsing:)`, the host parser as other packages call it.
@Suite struct HostParsingTests {
  @Test func parsesADomainAsASpecialURLsHost() {
    #expect(WebURL.Host(parsing: "EXAMPLE.com") == .domain("example.com"))
    #expect(WebURL.Host(parsing: "\u{2615}.example") == .domain("xn--53h.example"))
  }

  @Test func parsesIPAddresses() {
    #expect(WebURL.Host(parsing: "127.0.0.1")?.serialized == "127.0.0.1")
    #expect(WebURL.Host(parsing: "[::1]")?.serialized == "[::1]")
  }

  @Test func failsWhereAURLWouldStopInstead() {
    #expect(WebURL.Host(parsing: "example.com/path") == nil)
    #expect(WebURL.Host(parsing: "example.com:80") == nil)
    #expect(WebURL.Host(parsing: "user@example.com") == nil)
    #expect(WebURL.Host(parsing: "") == nil)
  }
}

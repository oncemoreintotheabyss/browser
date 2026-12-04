import Testing

@testable import WebSecurity

@Suite struct StrictTransportSecurityTests {
  /// RFC 6797 section 6.2's examples, and variations the section 6.1 grammar allows.
  @Test(arguments: [
    ("max-age=31536000", 31_536_000, false),
    ("max-age=15768000 ; includeSubDomains", 15_768_000, true),
    ("max-age=\"31536000\"", 31_536_000, false),
    ("max-age=0", 0, false),
    ("MAX-AGE=1; INCLUDESUBDOMAINS", 1, true),
    ("includeSubDomains; max-age=1", 1, true),
    (";; max-age=1 ;;", 1, false),
    ("max-age=1; preload", 1, false),
    ("max-age=1; unknown=\"a;b\\\"c\"", 1, false),
    ("max-age=1; unknown=token", 1, false),
    ("max-age=00000000000000000000001", 1, false),
    ("max-age=99999999999999999999", 2_147_483_648, false),
  ])
  func parses(fieldValue: String, maxAge: Int64, includeSubDomains: Bool) throws {
    let header = try #require(StrictTransportSecurity(parsing: fieldValue))
    #expect(header.maxAge == maxAge)
    #expect(header.includeSubDomains == includeSubDomains)
  }

  @Test(arguments: [
    "", "includeSubDomains", "max-age", "max-age=", "max-age=-1", "max-age=1.5", "max-age=abc",
    "max-age=1; max-age=2", "max-age=1; MAX-AGE=1",
    "max-age=1; includeSubDomains; includesubdomains",
    "max-age=1, max-age=2", "max-age=1; includeSubDomains=yes", "max-age=\"1", "max-age=1 2",
    "max-age=1; =x", "max-age=1; unknown=\"\u{01}\"",
  ])
  func ignoresWhatDoesNotFitTheGrammar(fieldValue: String) {
    #expect(StrictTransportSecurity(parsing: fieldValue) == nil)
  }
}

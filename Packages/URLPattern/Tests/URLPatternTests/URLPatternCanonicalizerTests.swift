import Testing

@testable import URLPattern

@Suite struct URLPatternCanonicalizerTests {
  private let canonicalizer = URLPatternCanonicalizer()

  @Test func lowercasesAProtocolAndRejectsAnInvalidOne() throws {
    #expect(try canonicalizer.canonicalizeProtocol("HTTPS") == "https")
    #expect(throws: URLPatternError.self) { try canonicalizer.canonicalizeProtocol("ht tp") }
  }

  @Test func percentEncodesCredentials() {
    #expect(canonicalizer.canonicalizeUsername("a b") == "a%20b")
    #expect(canonicalizer.canonicalizePassword("p@ss") == "p%40ss")
  }

  @Test func parsesAHostname() throws {
    #expect(try canonicalizer.canonicalizeHostname("EXAMPLE.com") == "example.com")
    #expect(try canonicalizer.canonicalizeHostname("\u{E9}") == "xn--9ca")
    #expect(throws: URLPatternError.self) { try canonicalizer.canonicalizeHostname("a%00b") }
  }

  @Test func lowercasesAnIPv6HostnameAndRejectsOtherCodePoints() throws {
    #expect(try canonicalizer.canonicalizeIPv6Hostname("[::AB]") == "[::ab]")
    #expect(throws: URLPatternError.self) { try canonicalizer.canonicalizeIPv6Hostname("[::g]") }
  }

  @Test func dropsTheProtocolsDefaultPort() throws {
    #expect(try canonicalizer.canonicalizePort("8080") == "8080")
    #expect(try canonicalizer.canonicalizePort("443", protocol: "https") == "")
    #expect(throws: URLPatternError.self) { try canonicalizer.canonicalizePort("99999") }
  }

  @Test func encodesAPathnamePieceWithOrWithoutALeadingSlash() {
    #expect(canonicalizer.canonicalizePathname("/a b/./c") == "/a%20b/c")
    #expect(canonicalizer.canonicalizePathname("a b") == "a%20b")
    #expect(canonicalizer.canonicalizePathname(".") == ".")
    #expect(canonicalizer.canonicalizePathname("") == "")
  }

  @Test func encodesAnOpaquePathname() throws {
    #expect(try canonicalizer.canonicalizeOpaquePathname("a b") == "a b")
  }

  @Test func encodesASearchAndAHash() {
    #expect(canonicalizer.canonicalizeSearch("a b") == "a%20b")
    #expect(canonicalizer.canonicalizeHash("a b") == "a%20b")
  }
}

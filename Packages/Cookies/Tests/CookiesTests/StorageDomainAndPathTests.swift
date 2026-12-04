import Cookies
import Testing

/// RFC 6265bis (draft-ietf-httpbis-rfc6265bis-22) 5.7 steps 7 to 11, and the
/// matching in 5.8.3 step 3.
struct StorageDomainAndPathTests {
  private let harness = StoreHarness()

  @Test func sendsAHostOnlyCookieToItsHostAlone() async throws {
    let stored = try await harness.set("https://www.example.com/", "a=1")
    #expect(stored.first??.isHostOnly == true)
    #expect(stored.first??.domain == "www.example.com")
    #expect(try await harness.cookies("https://www.example.com/") == "a=1")
    #expect(try await harness.cookies("https://sub.www.example.com/") == "")
    #expect(try await harness.cookies("https://example.com/") == "")
  }

  @Test func sendsADomainCookieToSubdomains() async throws {
    let stored = try await harness.set("https://www.example.com/", "a=1; Domain=.EXAMPLE.com")
    #expect(stored.first??.isHostOnly == false)
    #expect(stored.first??.domain == "example.com")
    #expect(try await harness.cookies("https://example.com/") == "a=1")
    #expect(try await harness.cookies("https://other.example.com/") == "a=1")
    #expect(try await harness.cookies("https://notexample.com/") == "")
  }

  @Test func ignoresADomainTheHostIsNotIn() async throws {
    let stored = try await harness.set(
      "https://www.example.com/", "a=1; Domain=other.com", "b=2; Domain=sub.www.example.com")
    #expect(stored == [nil, nil])
  }

  @Test func ignoresADomainWithNonASCIIBytes() async throws {
    #expect(try await harness.set("https://example.com/", "a=1; Domain=ex\u{E4}mple.com") == [nil])
  }

  @Test func ignoresAPublicSuffixDomain() async throws {
    let stored = try await harness.set("https://www.example.co.uk/", "a=1; Domain=co.uk")
    #expect(stored == [nil])
  }

  @Test func treatsAPublicSuffixDomainEqualToTheHostAsHostOnly() async throws {
    let stored = try await harness.set("https://github.io/", "a=1; Domain=github.io")
    #expect(stored.first??.isHostOnly == true)
    #expect(try await harness.cookies("https://someone.github.io/") == "")
  }

  @Test func allowsADomainCookieOnAnIPAddressOnlyForThatAddress() async throws {
    try await harness.set("http://192.168.0.1/", "a=1; Domain=192.168.0.1", "b=2; Domain=168.0.1")
    #expect(try await harness.cookies("http://192.168.0.1/") == "a=1")
  }

  @Test func ignoresARequestWithoutAHost() async throws {
    #expect(try await harness.set("file:///tmp/a", "a=1") == [nil])
  }

  @Test func usesTheDefaultPathWithoutAPathAttribute() async throws {
    let stored = try await harness.set("https://example.com/a/b/c", "a=1", "b=2; Path=relative")
    #expect(stored.map { $0?.path } == ["/a/b", "/a/b"])
  }

  @Test func usesSlashAsTheDefaultPathForTopLevelResources() async throws {
    let stored = try await harness.set("https://example.com/page", "a=1")
    #expect(stored.first??.path == "/")
  }

  @Test func sendsACookieOnlyToPathsItsPathMatches() async throws {
    try await harness.set("https://example.com/", "a=1; Path=/docs")
    #expect(try await harness.cookies("https://example.com/docs") == "a=1")
    #expect(try await harness.cookies("https://example.com/docs/page") == "a=1")
    #expect(try await harness.cookies("https://example.com/docsearch") == "")
    #expect(try await harness.cookies("https://example.com/") == "")
  }

  @Test func matchesAPathEndingInSlashAsAPrefix() async throws {
    try await harness.set("https://example.com/", "a=1; Path=/docs/")
    #expect(try await harness.cookies("https://example.com/docs/x") == "a=1")
    #expect(try await harness.cookies("https://example.com/docs") == "")
  }

  @Test func takesTheLastDomainAndPathAttributes() async throws {
    let stored = try await harness.set(
      "https://www.example.com/",
      "a=1; Domain=other.com; Domain=example.com; Path=/x; Path=/y"
    )
    #expect(stored.first??.domain == "example.com")
    #expect(stored.first??.path == "/y")
  }
}

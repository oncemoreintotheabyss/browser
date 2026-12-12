import Cookies
import Testing

/// RFC 6265bis (draft-ietf-httpbis-rfc6265bis-22) 5.7 steps 12 to 16 and 20 to
/// 22, and the matching in 5.8.3 step 3.
struct StorageSecurityTests {
  private let harness = StoreHarness()

  @Test func ignoresASecureCookieFromAnInsecureURL() async throws {
    #expect(try await harness.set("http://example.com/", "a=1; Secure") == [nil])
  }

  @Test func sendsASecureCookieOnlyOverASecureConnection() async throws {
    try await harness.set("https://example.com/", "a=1; Secure")
    #expect(try await harness.cookies("https://example.com/") == "a=1")
    #expect(try await harness.cookies("http://example.com/") == "")
  }

  @Test func treatsLoopbackHostsAsSecure() async throws {
    let stored = try await harness.set("http://localhost/", "a=1; Secure")
    #expect(stored.first??.isSecureOnly == true)
    #expect(try await harness.cookies("http://localhost/") == "a=1")
    #expect(try await harness.set("http://127.0.0.1/", "b=2; Secure").first??.name == "b")
  }

  @Test func keepsHttpOnlyCookiesFromNonHTTPAPIs() async throws {
    try await harness.set("https://example.com/", "a=1; HttpOnly", "b=2")
    let script = StoreHarness.request("https://example.com/", api: .nonHTTP)
    #expect(try await harness.store.cookieString(for: script) == "b=2")
    #expect(try await harness.store.receive(setCookie: "c=3; HttpOnly", for: script) == nil)
    #expect(try await harness.store.receive(setCookie: "a=evil", for: script) == nil)
    #expect(try await harness.cookies("https://example.com/") == "a=1; b=2")
  }

  @Test func refusesAnInsecureCookieThatWouldOverlayASecureOne() async throws {
    try await harness.set("https://example.com/", "a=secure; Secure; Path=/login")
    let stored = try await harness.set(
      "http://example.com/",
      "a=1; Path=/login",
      "a=2; Path=/login/en",
      "a=3; Path=/",
      "a=4; Domain=example.com; Path=/login"
    )
    #expect(stored.map { $0?.value } == [nil, nil, "3", nil])
  }

  @Test func requiresSecureForTheSecurePrefixInAnyCase() async throws {
    let stored = try await harness.set(
      "https://example.com/",
      "__Secure-a=1",
      "__SECURE-b=2",
      "__Secure-c=3; Secure; Domain=example.com"
    )
    #expect(stored.map { $0?.name } == [nil, nil, "__Secure-c"])
  }

  @Test func requiresSecureHostOnlyAndRootPathForTheHostPrefix() async throws {
    let stored = try await harness.set(
      "https://example.com/dir/page",
      "__Host-a=1; Secure",
      "__host-b=2; Secure; Path=/; Domain=example.com",
      "__Host-c=3; Path=/",
      "__Host-d=4; Secure; Path=/dir",
      "__HOST-e=5; Secure; Path=/"
    )
    #expect(stored.map { $0?.name } == [nil, nil, nil, nil, "__HOST-e"])
  }

  /// draft-ietf-httpbis-layered-cookies: the `Path` attribute itself must say "/"; a default
  /// path of "/" from an empty or relative `Path` does not do.
  @Test func requiresAnExplicitRootPathForTheHostPrefix() async throws {
    let stored = try await harness.set(
      "https://example.com/",
      "__Host-a=1; Secure; Path=",
      "__Host-b=2; Secure; Path",
      "__Host-c=3; Secure; Path=dir",
      "__Host-d=4; Secure; Path=/"
    )
    #expect(stored.map { $0?.name } == [nil, nil, nil, "__Host-d"])
  }

  /// draft-ietf-httpbis-layered-cookies: `__Http-` needs `Secure` and `HttpOnly`, and so can
  /// only come over HTTP.
  @Test func requiresSecureAndHttpOnlyForTheHttpPrefix() async throws {
    let stored = try await harness.set(
      "https://example.com/dir/page",
      "__Http-a=1; Secure",
      "__Http-b=2; HttpOnly",
      "__HTTP-c=3; Secure; HttpOnly; Domain=example.com"
    )
    #expect(stored.map { $0?.name } == [nil, nil, "__HTTP-c"])
  }

  @Test func requiresTheHostAndHttpRulesForTheHostHttpPrefix() async throws {
    let stored = try await harness.set(
      "https://example.com/dir/page",
      "__Host-Http-a=1; Secure; Path=/",
      "__Host-Http-b=2; Secure; HttpOnly; Path=/dir",
      "__Host-Http-c=3; Secure; HttpOnly; Path=/; Domain=example.com",
      "__host-http-d=4; Secure; HttpOnly; Path=/"
    )
    #expect(stored.map { $0?.name } == [nil, nil, nil, "__host-http-d"])
  }

  @Test func refusesANamelessCookieWhoseValueLooksPrefixed() async throws {
    let stored = try await harness.set(
      "https://example.com/", "__Secure-a; Secure", "=__host-b; Secure; Path=/",
      "__http-c; Secure; HttpOnly")
    #expect(stored == [nil, nil, nil])
  }

  @Test func ignoresACookieWithNeitherNameNorValue() async throws {
    #expect(try await harness.set("https://example.com/", "=", "; Secure") == [nil, nil])
  }

  @Test func sendsANamelessCookieAsItsValue() async throws {
    try await harness.set("https://example.com/", "token")
    #expect(try await harness.cookies("https://example.com/") == "token")
  }
}

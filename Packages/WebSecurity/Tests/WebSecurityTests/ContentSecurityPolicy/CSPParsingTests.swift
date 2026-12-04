import Testing

@testable import WebSecurity

@Suite struct CSPParsingTests {
  @Test func parsesDirectivesLowercasingNamesAndKeepingTheFirstOfADuplicate() {
    let policy = ContentSecurityPolicy(
      parsing: " Script-SRC 'self'  https://a.example ;; img-src *; script-src 'none'",
      source: .header,
      disposition: .enforce
    )
    #expect(policy.directives.map(\.name) == ["script-src", "img-src"])
    #expect(policy.directive(named: "script-src")?.value == ["'self'", "https://a.example"])
    #expect(policy.serialized == "script-src 'self' https://a.example; img-src *")
  }

  @Test func ignoresNonASCIITokensAndDirectivesWithControlCharacters() {
    let policy = ContentSecurityPolicy(
      parsing: "img-src caf\u{E9}.example; media-src 'self'\u{01}; font-src 'none'",
      source: .header,
      disposition: .report
    )
    #expect(policy.directives.map(\.name) == ["font-src"])
    #expect(policy.disposition == .report)
  }

  @Test func splitsHeaderValuesOnCommasAndDropsEmptyPolicies() {
    let policies = ContentSecurityPolicy.policies(
      parsingHeaderValues: ["img-src 'none', ;", "script-src 'self'"],
      disposition: .enforce
    )
    #expect(policies.map(\.serialized) == ["img-src 'none'", "script-src 'self'"])
    #expect(policies.allSatisfy { $0.source == .header })
  }

  @Test func metaPoliciesDropDirectivesAMetaCannotDeliver() throws {
    let policy = try #require(
      ContentSecurityPolicy(
        parsingMetaContent: "frame-ancestors 'none'; img-src 'self'; sandbox; report-uri /r"
      )
    )
    #expect(policy.serialized == "img-src 'self'")
    #expect(policy.source == .meta)
    #expect(policy.disposition == .enforce)
    #expect(ContentSecurityPolicy(parsingMetaContent: "frame-ancestors 'none'") == nil)
  }

  @Test func parsesKeywordsNoncesAndHashesCaseInsensitively() {
    #expect(CSPSourceExpression(parsing: "'SELF'") == .keyword(.self))
    #expect(CSPSourceExpression(parsing: "'Nonce-abc+/=='") == .nonce("abc+/=="))
    #expect(CSPSourceExpression(parsing: "'SHA256-a_b-c='") == .hash(.sha256, "a_b-c="))
    #expect(CSPSourceExpression(parsing: "*") == .wildcard)
  }

  @Test(arguments: [
    "'unsafe-inline'X", "'self''unsafe-inline'", "'self'/foo/", "'nonce-'", "'nonce-a==='",
    "'sha1-abc'", "'strict-dynamic'X", "https://", "a..example", "*.", "example.com:8x",
    "example.com//path", "example.com/a;b", "caf\u{E9}.example",
  ])
  func rejectsWhatIsNotASourceExpression(token: String) {
    #expect(CSPSourceExpression(parsing: token) == nil)
  }

  @Test func parsesSchemeAndHostSources() {
    #expect(CSPSourceExpression(parsing: "custom-scheme.v2:") == .scheme("custom-scheme.v2"))
    let full = CSPHostSource(scheme: "https", host: "*.example.com", port: "*", path: "/a/%20b/")
    #expect(CSPSourceExpression(parsing: "https://*.example.com:*/a/%20b/") == .host(full))
    #expect(
      CSPSourceExpression(parsing: "example.com.") == .host(CSPHostSource(host: "example.com.")))
    #expect(CSPSourceExpression(parsing: "*:8080") == .host(CSPHostSource(host: "*", port: "8080")))
  }
}

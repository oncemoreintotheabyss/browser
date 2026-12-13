import Testing
import WebSecurity
import WebURL

@testable import SwiftEngine

/// A `<base href>` that the document's Content Security Policy `base-uri` blocks is not the
/// document's base URL: links, images, stylesheets, and scripts resolve against the
/// document's own URL instead (HTML's "set the frozen base URL", CSP's "Is base allowed for
/// Document?"). `pages/based.html` has `<base href="https://elsewhere.test/folder/">`.
@Suite struct BaseURLPolicyTests {
  static func resolver(policy: String?) async throws -> LinkResolver {
    let document = try await FixtureTransport.document("based.html")
    let cspList = policy.map {
      CSPList(
        contentSecurityPolicy: [$0], contentSecurityPolicyReportOnly: [],
        responseURL: document.url)
    }
    return LinkResolver(
      tree: document.tree.dom, document: document.document, documentURL: document.url,
      cspList: cspList)
  }

  @Test func withoutAPolicyTheBaseElementIsTheBase() async throws {
    let resolver = try await Self.resolver(policy: nil)
    #expect(resolver.baseURL == WebURL("https://elsewhere.test/folder/"))
  }

  @Test func aPolicyThatAllowsTheBaseKeepsIt() async throws {
    let resolver = try await Self.resolver(policy: "base-uri https://elsewhere.test")
    #expect(resolver.baseURL == WebURL("https://elsewhere.test/folder/"))
  }

  @Test func aBlockedBaseFallsBackToTheDocumentURL() async throws {
    let resolver = try await Self.resolver(policy: "base-uri 'self'")
    #expect(resolver.baseURL == FixtureTransport.url("based.html"))
  }

  @Test func aReportOnlyPolicyDoesNotBlock() async throws {
    let document = try await FixtureTransport.document("based.html")
    let cspList = CSPList(
      contentSecurityPolicy: [], contentSecurityPolicyReportOnly: ["base-uri 'none'"],
      responseURL: document.url)
    let resolver = LinkResolver(
      tree: document.tree.dom, document: document.document, documentURL: document.url,
      cspList: cspList)
    #expect(resolver.baseURL == WebURL("https://elsewhere.test/folder/"))
  }
}

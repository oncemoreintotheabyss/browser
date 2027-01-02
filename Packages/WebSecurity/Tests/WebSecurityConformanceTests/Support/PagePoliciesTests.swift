import DOM
import DocumentParser
import Foundation
import ScriptEngineInterface
import Testing
import WPTTestharness
import WebSecurity
import WebURL

@testable import WPTPagePolicies

@MainActor
@Suite struct PagePoliciesTests {
  private func policies(_ path: String) -> PagePolicies {
    let page = TestharnessPage(path: path, root: Suite.url("wpt"), origin: TestharnessPage.origin)
    return PagePolicies(servedHeaders: page.servedHeaders)
  }

  /// The names of the directives the document's policies have.
  private func directives(
    of document: NodeID, in tree: DocumentTree, by policies: PagePolicies
  ) -> [String] {
    policies.list(of: document, in: tree.dom).policies.flatMap(\.directives).map(\.name)
  }

  @Test func hasHeaderPoliciesWhenTheHeadersFileGivesOne() {
    #expect(policies("content-security-policy/nonce-hiding/nonces.html").hasHeaderPolicies)
  }

  @Test func hasHeaderPoliciesWhenASubstitutedHeadersFileGivesOne() {
    let path =
      "content-security-policy/script-src/"
      + "script-src-multiple-policies-one-using-hashing-algorithms.html"

    #expect(policies(path).hasHeaderPolicies)
  }

  @Test func hasNoHeaderPoliciesWithoutAHeadersFile() {
    #expect(
      !policies("content-security-policy/nonce-hiding/nonce-hiding-move-document.html")
        .hasHeaderPolicies)
  }

  @Test func aPolicyStaysOnceItsMetaElementIsRemoved() throws {
    let html = try String(
      contentsOf: Suite.fixture("content-security-policy/meta-policies.html"), encoding: .utf8)
    var tree = DocumentTree()
    let document = tree.parseDocument(html)
    let policies = PagePolicies(servedHeaders: [])

    #expect(directives(of: document, in: tree, by: policies) == ["img-src"])

    let meta = try #require(tree.dom.elements(withTagName: "meta", in: document).first)
    tree.dom.remove(meta)

    #expect(directives(of: document, in: tree, by: policies) == ["img-src"])
    #expect(directives(of: document, in: tree, by: PagePolicies(servedHeaders: [])).isEmpty)
  }

  @Test func aLaterMetaElementsPolicyIsNotThereForAnElementTheParserInserted() throws {
    let html = try String(
      contentsOf: Suite.fixture("content-security-policy/meta-policies.html"), encoding: .utf8)
    var tree = DocumentTree()
    let document = tree.parseDocument(html)
    let title = try #require(tree.dom.elements(withTagName: "title", in: document).first)
    let body = try #require(tree.dom.elements(withTagName: "body", in: document).first)
    let policies = PagePolicies(servedHeaders: [])

    let before = policies.list(of: document, in: tree.dom, forParserInserted: title)
    let after = policies.list(of: document, in: tree.dom, forParserInserted: body)

    #expect(before.policies.isEmpty)
    #expect(after.policies.count == 1)
  }

  @Test func anInheritedListKeepsItsPoliciesAndWhatSelfStandsFor() throws {
    let html = try String(
      contentsOf: Suite.fixture("content-security-policy/meta-policies.html"), encoding: .utf8)
    var tree = DocumentTree()
    let document = tree.parseDocument(html)
    tree.dom.setURL("about:srcdoc", of: document)
    let parents = CSPList(
      contentSecurityPolicy: ["script-src 'self'"], contentSecurityPolicyReportOnly: [],
      responseURL: try #require(WebURL("https://example.org/page.html")))
    let policies = PagePolicies(inheriting: parents)

    #expect(directives(of: document, in: tree, by: policies) == ["script-src", "img-src"])
    #expect(
      policies.list(of: document, in: tree.dom).selfOrigin.serialized == "https://example.org")
    #expect(policies.hasHeaderPolicies)
  }

  @Test func anEnforcedSandboxDirectiveWithoutAllowSameOriginSandboxesTheOrigin() {
    let sandboxes = { (name: String, value: String) in
      PagePolicies(servedHeaders: [HeaderEntry(name: name, value: value)]).sandboxesOrigin
    }

    #expect(sandboxes("Content-Security-Policy", "sandbox allow-scripts"))
    #expect(!sandboxes("Content-Security-Policy", "sandbox allow-scripts Allow-Same-Origin"))
    #expect(!sandboxes("Content-Security-Policy-Report-Only", "sandbox"))
    #expect(!sandboxes("Content-Security-Policy", "script-src 'self'"))
  }
}

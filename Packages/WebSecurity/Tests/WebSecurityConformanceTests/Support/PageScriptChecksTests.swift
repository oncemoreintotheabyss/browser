import DOM
import DocumentParser
import Foundation
import ScriptEngineInterface
import Testing
import WPTTestharness

@testable import WPTPagePolicies

@MainActor
@Suite struct PageScriptChecksTests {
  private let checks = PageScriptChecks(policies: PagePolicies(servedHeaders: []))

  /// The fixture page, parsed at a URL of wptserve's, and its `script` elements in order.
  private func page() throws -> (tree: DOMTree, scripts: [NodeID]) {
    let html = try String(
      contentsOf: Suite.fixture("content-security-policy/pages/script-nonce.html"),
      encoding: .utf8)
    var tree = DocumentTree()
    let document = tree.parseDocument(html)
    tree.dom.setURL("http://web-platform.test:8000/page.html", of: document)
    return (tree.dom, tree.dom.elements(withTagName: "script", in: document))
  }

  @Test func anInlineScriptWithTheNonceRuns() throws {
    let (tree, scripts) = try page()

    let check = checks.inlineScript(
      scripts[0], text: "allowed();", nonce: "abc", isParserInserted: true, in: tree)

    #expect(check == ScriptPolicyCheck(isBlocked: false))
  }

  @Test func theNonceItIsGivenCountsNotItsAttribute() throws {
    let (tree, scripts) = try page()

    let hidden = checks.inlineScript(
      scripts[4], text: "hidden();", nonce: "abc", isParserInserted: true, in: tree)
    let emptied = checks.inlineScript(
      scripts[0], text: "allowed();", nonce: "", isParserInserted: true, in: tree)

    #expect(!hidden.isBlocked)
    #expect(emptied.isBlocked)
  }

  @Test func anInlineScriptWithoutItIsBlockedWithAViolation() throws {
    let (tree, scripts) = try page()

    let check = checks.inlineScript(
      scripts[1], text: "blocked();", nonce: "", isParserInserted: true, in: tree)

    #expect(check.isBlocked)
    #expect(
      check.violations == [
        SecurityPolicyViolation(
          effectiveDirective: "script-src-elem", blockedURI: "inline", sample: "blocked();",
          originalPolicy: "script-src 'nonce-abc' 'report-sample'", isReportOnly: false)
      ])
  }

  @Test func anExternalScriptsRequestCarriesItsNonce() throws {
    let (tree, scripts) = try page()

    let allowed = checks.scriptRequest(
      ResourceRequest(url: "http://web-platform.test:8000/allowed.js", destination: "script"),
      element: scripts[2], nonce: "abc", isParserInserted: true, in: tree)
    let blocked = checks.scriptRequest(
      ResourceRequest(url: "http://web-platform.test:8000/blocked.js", destination: "script"),
      element: scripts[3], nonce: "", isParserInserted: true, in: tree)

    #expect(allowed == ScriptPolicyCheck(isBlocked: false))
    #expect(blocked.isBlocked)
    #expect(blocked.violations.map(\.blockedURI) == ["http://web-platform.test:8000/blocked.js"])
  }
}

import DOM
import DocumentParser
import Foundation
import ScriptEngineInterface
import Testing

@testable import WPTPagePolicies

@MainActor
@Suite struct PageHandlerChecksTests {
  private let checks = PageHandlerChecks(policies: PagePolicies(servedHeaders: []))

  /// The fixture page, parsed at a URL of wptserve's, and its `div` elements in order.
  private func page() throws -> (tree: DOMTree, elements: [NodeID]) {
    let html = try String(
      contentsOf: Suite.fixture("content-security-policy/pages/event-handler-hash.html"),
      encoding: .utf8)
    var tree = DocumentTree()
    let document = tree.parseDocument(html)
    tree.dom.setURL("http://web-platform.test:8000/page.html", of: document)
    return (tree.dom, tree.dom.elements(withTagName: "div", in: document))
  }

  @Test func aHandlerWhoseHashThePolicyAllowsRuns() throws {
    let (tree, elements) = try page()

    let check = checks.eventHandlerAttribute(
      elements[0], name: "onclick", value: "allowed();", in: tree)

    #expect(check == InlineBehaviorCheck(isBlocked: false))
  }

  @Test func anotherIsBlockedWithAScriptSourceAttributeViolation() throws {
    let (tree, elements) = try page()

    let check = checks.eventHandlerAttribute(
      elements[1], name: "onclick", value: "blocked();", in: tree)

    #expect(check.isBlocked)
    #expect(
      check.violations == [
        SecurityPolicyViolation(
          effectiveDirective: "script-src-attr", blockedURI: "inline", sample: "blocked();",
          originalPolicy:
            "script-src 'unsafe-hashes' 'sha256-DgvE5Zre2x5KVa+qsj7Ra9YCJOtObsOUIdWrhZFK78M='"
            + " 'report-sample'",
          isReportOnly: false)
      ])
  }
}

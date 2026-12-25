import DOM
import DocumentParser
import ScriptEngineInterface
import Testing

/// Enforcement that requires trusted types for every sink and allows only policies named
/// `allowed`, reporting what it blocks: enough for an engine's tests. The page's own reads
/// the document's Content Security Policies.
@MainActor
final class AllowedPolicyOnly: TrustedTypesEnforcement {
  func policyCreation(
    named policyName: String, created: [String], document: NodeID, in tree: DOMTree
  ) -> TrustedTypesCheck {
    guard policyName != "allowed" else { return .allowed }
    return Self.blocked("trusted-types", "trusted-types-policy", sample: policyName)
  }

  func requiresTrustedTypes(document: NodeID, in tree: DOMTree, includingReportOnly: Bool)
    -> Bool
  {
    true
  }

  func sinkTypeMismatch(sink: String, source: String, document: NodeID, in tree: DOMTree)
    -> TrustedTypesCheck
  {
    Self.blocked("require-trusted-types-for", "trusted-types-sink", sample: sink + "|" + source)
  }

  private static func blocked(_ directive: String, _ blockedURI: String, sample: String)
    -> TrustedTypesCheck
  {
    let violation = TrustedTypesViolation(
      effectiveDirective: directive, blockedURI: blockedURI, sample: sample,
      originalPolicy: "require-trusted-types-for 'script'; trusted-types allowed",
      isReportOnly: false)
    return TrustedTypesCheck(isBlocked: true, violations: [violation])
  }
}

/// Selectors that never parse: these tests do not match anything.
private struct NoSelectors: SelectorParsing {
  func parseSelectorList(_ text: String) throws(DOMError) -> any ElementSelector {
    throw .syntax
  }
}

/// Computed style with no properties.
private struct NoComputedStyle: ComputedStyleReading {
  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    ""
  }
}

@MainActor
@Suite struct TrustedTypesEnforcementTests {
  @Test func aHostEnforcesTrustedTypesOnlyWhenThePageGivesItTheChecks() {
    let without = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())
    let with = DocumentHost(
      selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      trustedTypes: AllowedPolicyOnly())

    #expect(without.trustedTypes == nil)
    #expect(with.trustedTypes != nil)
  }

  @Test func aBlockedCheckCarriesItsViolations() throws {
    var tree = DocumentTree()
    let document = tree.parseDocument("<p>text</p>")
    let enforcement = AllowedPolicyOnly()

    let allowed = enforcement.policyCreation(
      named: "allowed", created: [], document: document, in: tree.dom)
    let blocked = enforcement.sinkTypeMismatch(
      sink: "Element innerHTML", source: "<b>", document: document, in: tree.dom)

    #expect(allowed == .allowed)
    #expect(blocked.isBlocked)
    #expect(blocked.violations.map(\.sample) == ["Element innerHTML|<b>"])
    #expect(blocked.violations.map(\.blockedURI) == ["trusted-types-sink"])
  }
}

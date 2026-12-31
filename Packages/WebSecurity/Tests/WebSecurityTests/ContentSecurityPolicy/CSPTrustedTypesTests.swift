import Testing
import WebURL

@testable import WebSecurity

@Suite struct CSPTrustedTypesTests {
  static func list(_ header: String, reportOnly: String? = nil) -> CSPList {
    CSPChecksTests.list(header, reportOnly: reportOnly, at: "https://a.example/")
  }

  @Test func aPolicyNamedInTrustedTypesMayBeCreated() {
    let list = Self.list("trusted-types one two")

    #expect(!list.shouldBlockTrustedTypePolicyCreation(named: "one", created: []).isBlocked)
    #expect(list.shouldBlockTrustedTypePolicyCreation(named: "three", created: []).isBlocked)
  }

  @Test func theWildcardAllowsAnyName() {
    let list = Self.list("trusted-types *")

    #expect(!list.shouldBlockTrustedTypePolicyCreation(named: "anything", created: []).isBlocked)
  }

  @Test func noneAndAnEmptyValueAllowNoPolicy() {
    #expect(
      Self.list("trusted-types 'none'")
        .shouldBlockTrustedTypePolicyCreation(named: "a", created: []).isBlocked)
    #expect(
      Self.list("trusted-types")
        .shouldBlockTrustedTypePolicyCreation(named: "a", created: []).isBlocked)
  }

  @Test func noneAmongNamesIsIgnored() {
    let list = Self.list("trusted-types 'none' a")

    #expect(!list.shouldBlockTrustedTypePolicyCreation(named: "a", created: []).isBlocked)
  }

  @Test func aSecondPolicyOfTheSameNameNeedsAllowDuplicates() {
    let strict = Self.list("trusted-types a")
    let lenient = Self.list("trusted-types a 'ALLOW-DUPLICATES'")

    #expect(strict.shouldBlockTrustedTypePolicyCreation(named: "a", created: ["a"]).isBlocked)
    #expect(!lenient.shouldBlockTrustedTypePolicyCreation(named: "a", created: ["a"]).isBlocked)
  }

  @Test func aBlockedCreationIsAViolationWithThePolicyNameAsItsSample() {
    let name = String(repeating: "x", count: 50)
    let result = Self.list("script-src 'self'", reportOnly: "trusted-types a")
      .shouldBlockTrustedTypePolicyCreation(named: name, created: [])

    #expect(!result.isBlocked)
    #expect(result.violations.map(\.effectiveDirective) == ["trusted-types"])
    #expect(result.violations.map(\.resource) == [.trustedTypesPolicy])
    #expect(result.violations.map(\.sample) == [String(repeating: "x", count: 40)])
  }

  @Test func withoutTrustedTypesEveryPolicyMayBeCreated() {
    let result = Self.list("script-src 'self'")
      .shouldBlockTrustedTypePolicyCreation(named: "a", created: ["a"])

    #expect(result == .allowed)
  }

  @Test func requireTrustedTypesForScriptRequiresThemForTheScriptGroup() {
    let enforced = Self.list("require-trusted-types-for 'script'")
    let reported = Self.list("script-src *", reportOnly: "require-trusted-types-for 'SCRIPT'")
    let other = Self.list("require-trusted-types-for 'style'")

    #expect(enforced.requiresTrustedTypes(includingReportOnly: false))
    #expect(!reported.requiresTrustedTypes(includingReportOnly: false))
    #expect(reported.requiresTrustedTypes(includingReportOnly: true))
    #expect(!other.requiresTrustedTypes(includingReportOnly: true))
  }

  @Test func aSinkTypeMismatchIsAViolationNamingTheSinkAndTheSource() {
    let source = String(repeating: "y", count: 45)
    let result = Self.list("require-trusted-types-for 'script'")
      .shouldBlockSinkTypeMismatch(sink: "Element innerHTML", source: source)

    #expect(result.isBlocked)
    #expect(result.violations.map(\.effectiveDirective) == ["require-trusted-types-for"])
    #expect(result.violations.map(\.resource) == [.trustedTypesSink])
    #expect(
      result.violations.map(\.sample) == ["Element innerHTML|" + String(repeating: "y", count: 40)]
    )
  }

  @Test func aReportOnlySinkTypeMismatchDoesNotBlock() {
    let result = Self.list("script-src *", reportOnly: "require-trusted-types-for 'script'")
      .shouldBlockSinkTypeMismatch(sink: "Element innerHTML", source: "a")

    #expect(!result.isBlocked)
    #expect(result.violations.count == 1)
  }

  @Test func trustedTypesEvalAllowsStringCompilationWhereTrustedTypesAreRequired() {
    let required = "require-trusted-types-for 'script'"
    let allowed = [
      "script-src 'trusted-types-eval'; \(required)",
      "script-src 'TRUSTED-TYPES-EVAL'; \(required)",
      "default-src 'trusted-types-eval'; \(required)",
      "script-src 'trusted-types-eval', \(required)",
    ]
    for header in allowed {
      #expect(Self.list(header).shouldBlockStringCompilation(source: "1") == .allowed, "\(header)")
    }
  }

  @Test func trustedTypesEvalAllowsNothingWhereNoEnforcedPolicyRequiresTrustedTypes() {
    let alone = Self.list("script-src 'trusted-types-eval'")
    let reported = Self.list(
      "script-src 'trusted-types-eval'", reportOnly: "require-trusted-types-for 'script'")

    #expect(alone.shouldBlockStringCompilation(source: "1").isBlocked)
    #expect(reported.shouldBlockStringCompilation(source: "1").isBlocked)
  }

  @Test func trustedTypesEvalInOnePolicyDoesNotAllowWhatAnotherBlocks() {
    let list = Self.list(
      "script-src 'trusted-types-eval'; require-trusted-types-for 'script', script-src 'self'")
    let result = list.shouldBlockStringCompilation(source: "1")

    #expect(result.isBlocked)
    #expect(result.violations.count == 1)
  }

  @Test func trustedTypesViolationsReportTheirKindAsTheBlockedURI() {
    #expect(CSPViolationReport.blockedURI(.trustedTypesPolicy) == "trusted-types-policy")
    #expect(CSPViolationReport.blockedURI(.trustedTypesSink) == "trusted-types-sink")
  }
}

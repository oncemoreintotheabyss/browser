import Infra

/// The checks Trusted Types runs against a CSP list: whether a policy may be created
/// (`trusted-types`), and whether an injection sink needs a trusted type
/// (`require-trusted-types-for`).
///
/// https://w3c.github.io/trusted-types/dist/spec/#integration-with-content-security-policy
extension CSPList {
  /// Should Trusted Type policy creation be blocked by Content Security Policy? Each policy with
  /// a `trusted-types` directive that does not allow `policyName` (or a second policy of that
  /// name, without `'allow-duplicates'`) adds a violation. `created` are the names of the
  /// policies created so far.
  ///
  /// https://w3c.github.io/trusted-types/dist/spec/#should-block-create-policy
  public func shouldBlockTrustedTypePolicyCreation(named policyName: String, created: [String])
    -> CSPCheckResult
  {
    var result = CSPCheckResult.allowed
    for policy in policies {
      guard let directive = policy.directive(named: "trusted-types"),
        Self.blocksCreation(of: policyName, created: created, by: directive)
      else { continue }
      result.add(
        CSPViolation(
          policy: policy, effectiveDirective: "trusted-types", resource: .trustedTypesPolicy,
          sample: String(policyName.prefix(40))))
    }
    return result
  }

  /// Does sink type require trusted types? Whether a policy's `require-trusted-types-for` names
  /// `sinkGroup`, counting a report-only policy only when `includingReportOnly`.
  ///
  /// https://w3c.github.io/trusted-types/dist/spec/#abstract-opdef-does-sink-type-require-trusted-types
  public func requiresTrustedTypes(sinkGroup: String = "'script'", includingReportOnly: Bool)
    -> Bool
  {
    policies.contains { policy in
      (policy.disposition == .enforce || includingReportOnly)
        && Self.requires(sinkGroup, policy)
    }
  }

  /// Should sink type mismatch violation be blocked by Content Security Policy? Each policy
  /// whose `require-trusted-types-for` names `sinkGroup` adds a violation whose sample is
  /// `sink`, then `|`, then the first 40 characters of `source`.
  ///
  /// https://w3c.github.io/trusted-types/dist/spec/#should-block-sink-type-mismatch
  public func shouldBlockSinkTypeMismatch(
    sink: String, sinkGroup: String = "'script'", source: String
  ) -> CSPCheckResult {
    var result = CSPCheckResult.allowed
    for policy in policies where Self.requires(sinkGroup, policy) {
      result.add(
        CSPViolation(
          policy: policy, effectiveDirective: "require-trusted-types-for",
          resource: .trustedTypesSink, sample: sink + "|" + String(source.prefix(40))))
    }
    return result
  }

  /// Steps 2.4 to 2.7 of "Should Trusted Type policy creation be blocked": `'none'` alone, a
  /// second policy of a name without `'allow-duplicates'`, or a name neither listed nor
  /// covered by `*`.
  private static func blocksCreation(
    of policyName: String, created: [String], by directive: CSPDirective
  ) -> Bool {
    let keywords = directive.value.map { $0.asciiLowercased() }
    if keywords == ["'none'"] { return true }
    if created.contains(policyName), !keywords.contains("'allow-duplicates'") { return true }
    let named = directive.value.contains { $0 == policyName && isPolicyName($0) }
    return !named && !directive.value.contains("*")
  }

  /// Whether `policy`'s `require-trusted-types-for` names `sinkGroup`, compared ASCII
  /// case-insensitively.
  private static func requires(_ sinkGroup: String, _ policy: ContentSecurityPolicy) -> Bool {
    guard let directive = policy.directive(named: "require-trusted-types-for") else {
      return false
    }
    let group = sinkGroup.asciiLowercased()
    return directive.value.contains { $0.asciiLowercased() == group }
  }

  /// Whether `token` is a tt-policy-name: one or more ASCII letters, digits, and
  /// `-#=_/@.%`.
  ///
  /// https://w3c.github.io/trusted-types/dist/spec/#trusted-types-csp-directive
  private static func isPolicyName(_ token: String) -> Bool {
    !token.isEmpty
      && token.unicodeScalars.allSatisfy { scalar in
        ("a"..."z").contains(scalar) || ("A"..."Z").contains(scalar) || ("0"..."9").contains(scalar)
          || "-#=_/@.%".unicodeScalars.contains(scalar)
      }
  }
}

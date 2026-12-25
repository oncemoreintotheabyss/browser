import DOM

/// The document's Content Security Policy answers for Trusted Types, which an engine's
/// `trustedTypes.createPolicy()` and injection sinks ask: whether `trusted-types` blocks a
/// policy's creation, whether `require-trusted-types-for 'script'` needs trusted types, and
/// whether a sink given a string is blocked. Each check that fails gives the violations to
/// report.
///
/// The page owns Content Security Policy (its parser and its checks); the engine owns the
/// Trusted Types API, its default policy, and the sinks. The engine asks each time, so a
/// policy a `<meta>` element delivers counts once the element is in the document.
///
/// https://w3c.github.io/trusted-types/dist/spec/#integration-with-content-security-policy
@MainActor
public protocol TrustedTypesEnforcement: AnyObject {
  /// Should Trusted Type policy creation be blocked by Content Security Policy? `created` are
  /// the names of the policies the global created before.
  ///
  /// https://w3c.github.io/trusted-types/dist/spec/#should-block-create-policy
  func policyCreation(
    named policyName: String, created: [String], document: NodeID, in tree: DOMTree
  ) -> TrustedTypesCheck

  /// Does sink type require trusted types? Whether a policy's `require-trusted-types-for`
  /// names `'script'`, counting a report-only policy only when `includingReportOnly`.
  ///
  /// https://w3c.github.io/trusted-types/dist/spec/#abstract-opdef-does-sink-type-require-trusted-types
  func requiresTrustedTypes(document: NodeID, in tree: DOMTree, includingReportOnly: Bool)
    -> Bool

  /// Should sink type mismatch violation be blocked by Content Security Policy? `sink` names
  /// the sink, such as `Element innerHTML`; `source` is the string it was given.
  ///
  /// https://w3c.github.io/trusted-types/dist/spec/#should-block-sink-type-mismatch
  func sinkTypeMismatch(sink: String, source: String, document: NodeID, in tree: DOMTree)
    -> TrustedTypesCheck
}

/// The outcome of a Trusted Types check: whether it blocked, and the violations to report. A
/// report-only policy adds a violation without blocking.
public struct TrustedTypesCheck: Sendable, Hashable {
  public var isBlocked: Bool
  public var violations: [TrustedTypesViolation]

  public init(isBlocked: Bool = false, violations: [TrustedTypesViolation] = []) {
    self.isBlocked = isBlocked
    self.violations = violations
  }

  /// Nothing blocked, nothing to report.
  public static let allowed = TrustedTypesCheck()
}

/// A violation a Trusted Types check found, as a `securitypolicyviolation` event carries it.
///
/// https://w3c.github.io/webappsec-csp/#violation-events
public struct TrustedTypesViolation: Sendable, Hashable {
  /// `trusted-types` or `require-trusted-types-for`.
  public var effectiveDirective: String
  /// `trusted-types-policy` or `trusted-types-sink`.
  public var blockedURI: String
  /// The policy's name, or the sink's name, `|`, and the start of the string it was given.
  public var sample: String
  /// The serialized policy that was violated.
  public var originalPolicy: String
  /// Whether the policy only reports.
  public var isReportOnly: Bool

  public init(
    effectiveDirective: String, blockedURI: String, sample: String, originalPolicy: String,
    isReportOnly: Bool
  ) {
    self.effectiveDirective = effectiveDirective
    self.blockedURI = blockedURI
    self.sample = sample
    self.originalPolicy = originalPolicy
    self.isReportOnly = isReportOnly
  }
}

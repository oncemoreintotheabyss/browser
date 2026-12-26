/// A Content Security Policy violation that the page found outside the engine, such as in a
/// connection's fetch, as a `securitypolicyviolation` event carries it.
///
/// https://w3c.github.io/webappsec-csp/#violation-events
public struct SecurityPolicyViolation: Sendable, Hashable {
  /// The directive that was violated, such as `connect-src`.
  public var effectiveDirective: String
  /// The URL that was blocked, as a report gives it, or a keyword such as `inline`.
  public var blockedURI: String
  /// The start of the blocked script or style, or the empty string.
  public var sample: String
  /// The serialized policy that was violated.
  public var originalPolicy: String
  /// Whether the policy only reports.
  public var isReportOnly: Bool

  public init(
    effectiveDirective: String, blockedURI: String, sample: String = "", originalPolicy: String,
    isReportOnly: Bool
  ) {
    self.effectiveDirective = effectiveDirective
    self.blockedURI = blockedURI
    self.sample = sample
    self.originalPolicy = originalPolicy
    self.isReportOnly = isReportOnly
  }
}

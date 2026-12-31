import WebURL

/// A violation of a policy, as data (section 2.4). The checks fill in what they know: the
/// policy, the effective directive, the resource, and the sample. The caller, which has the
/// global object, adds the document's URL, its referrer, its status, and where the script was,
/// fires the `securitypolicyviolation` event, and sends the reports `CSPViolationReport`
/// describes.
///
/// https://w3c.github.io/webappsec-csp/#framework-violation
public struct CSPViolation: Sendable, Hashable {
  /// What violated the policy.
  public enum Resource: Sendable, Hashable {
    case inline
    case eval
    case wasmEval
    /// A Trusted Types policy whose creation `trusted-types` does not allow.
    case trustedTypesPolicy
    /// A string given to an injection sink that `require-trusted-types-for` needs a trusted
    /// type for.
    case trustedTypesSink
    case url(WebURL)
    /// The serialized origin, alone, of a cross-origin frame's URL.
    case origin(String)
  }

  public var policy: ContentSecurityPolicy
  public var effectiveDirective: String
  public var resource: Resource
  /// The first 40 characters of the inline source, when the directive asks for
  /// `'report-sample'`; otherwise empty.
  public var sample: String

  /// The URL of the global object whose policy was violated.
  public var url: WebURL?
  public var referrer: WebURL?
  public var status: Int
  public var sourceFile: WebURL?
  public var lineNumber: Int
  public var columnNumber: Int

  public init(
    policy: ContentSecurityPolicy,
    effectiveDirective: String,
    resource: Resource,
    sample: String = ""
  ) {
    self.policy = policy
    self.effectiveDirective = effectiveDirective
    self.resource = resource
    self.sample = sample
    self.status = 0
    self.lineNumber = 0
    self.columnNumber = 0
  }

  public var disposition: ContentSecurityPolicy.Disposition { policy.disposition }

  /// The first 40 characters of `source` when `directive` holds `'report-sample'`.
  static func sample(of source: String, for directive: CSPDirective) -> String {
    directive.contains(.reportSample) ? String(source.prefix(40)) : ""
  }
}

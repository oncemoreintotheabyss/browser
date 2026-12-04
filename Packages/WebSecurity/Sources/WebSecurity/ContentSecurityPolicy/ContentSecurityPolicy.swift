/// A Content Security Policy: an ordered set of directives, with how it was delivered and whether
/// it is enforced or only reported.
///
/// Content Security Policy Level 3, section 2.2: https://w3c.github.io/webappsec-csp/#framework-policy
public struct ContentSecurityPolicy: Sendable, Hashable {
  /// Whether a policy blocks what it does not allow or only reports it.
  public enum Disposition: String, Sendable, Hashable {
    case enforce
    case report
  }

  /// How a policy was delivered.
  public enum Source: String, Sendable, Hashable {
    case header
    case meta
  }

  public var directives: [CSPDirective]
  public var disposition: Disposition
  public var source: Source

  public init(directives: [CSPDirective], disposition: Disposition, source: Source) {
    self.directives = directives
    self.disposition = disposition
    self.source = source
  }

  /// The first directive named `name`, which is lowercase.
  public func directive(named name: String) -> CSPDirective? {
    directives.first { $0.name == name }
  }

  /// Whether the policy has a directive named `name`.
  public func contains(_ name: String) -> Bool {
    directive(named: name) != nil
  }

  /// The serialized CSP: each directive's name and value, joined by "; ".
  public var serialized: String {
    directives.map(\.serialized).joined(separator: "; ")
  }
}

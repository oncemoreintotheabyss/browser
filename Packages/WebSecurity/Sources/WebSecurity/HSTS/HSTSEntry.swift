import Foundation

/// A Known HSTS Host: its domain name, when it stops being known, and whether its subdomains
/// are included (RFC 6797 section 8.1.1).
public struct HSTSEntry: Sendable, Hashable {
  /// The domain name, ASCII lowercase, without a trailing dot.
  public var host: String
  public var expiry: Date
  public var includeSubDomains: Bool

  public init(host: String, expiry: Date, includeSubDomains: Bool) {
    self.host = host
    self.expiry = expiry
    self.includeSubDomains = includeSubDomains
  }
}

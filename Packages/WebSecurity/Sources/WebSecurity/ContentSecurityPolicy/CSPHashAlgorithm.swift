/// The digest algorithms a hash source names.
///
/// https://w3c.github.io/webappsec-csp/#grammardef-hash-algorithm
public enum CSPHashAlgorithm: String, Sendable, Hashable, CaseIterable {
  case sha256
  case sha384
  case sha512
}

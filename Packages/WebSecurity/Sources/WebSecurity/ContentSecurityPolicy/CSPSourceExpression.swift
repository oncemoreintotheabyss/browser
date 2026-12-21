import Infra

/// One source expression of a source list.
///
/// https://w3c.github.io/webappsec-csp/#framework-directive-source-list
public enum CSPSourceExpression: Sendable, Hashable {
  /// `*`.
  case wildcard
  /// A scheme source such as `https:`, without its colon.
  case scheme(String)
  case host(CSPHostSource)
  case keyword(CSPKeyword)
  /// A nonce source's base64 value: `'nonce-abc'` is `nonce("abc")`.
  case nonce(String)
  /// A hash source: `'sha256-abc'` is `hash(.sha256, "abc")`.
  case hash(CSPHashAlgorithm, String)

  /// Parses one token of a directive's value, or nil when it is not a source expression.
  public init?(parsing token: String) {
    if token == "*" {
      self = .wildcard
    } else if token.hasPrefix("'") {
      guard let quoted = Self.quoted(token) else { return nil }

      self = quoted
    } else if token.hasSuffix(":"), CSPSourceGrammar.isScheme(token.dropLast()) {
      self = .scheme(String(token.dropLast()))
    } else {
      guard let host = CSPSourceGrammar.hostSource(token) else { return nil }

      self = .host(host)
    }
  }

  /// A keyword, nonce source, or hash source; the grammar's quoted strings are case-insensitive.
  private static func quoted(_ token: String) -> CSPSourceExpression? {
    let lowercased = token.asciiLowercased()
    if let keyword = CSPKeyword(rawValue: lowercased) {
      return .keyword(keyword)
    }
    guard token.count > 2, token.hasSuffix("'") else { return nil }

    let inner = token.dropFirst().dropLast()
    guard let dash = inner.firstIndex(of: "-") else { return nil }

    let prefix = String(inner[..<dash]).asciiLowercased()
    let value = String(inner[inner.index(after: dash)...])
    guard CSPSourceGrammar.isBase64Value(value) else { return nil }

    if prefix == "nonce" {
      return .nonce(value)
    }
    guard let algorithm = CSPHashAlgorithm(rawValue: prefix) else { return nil }

    return .hash(algorithm, value)
  }
}

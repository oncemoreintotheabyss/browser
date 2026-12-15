extension CSPSourceExpression {
  /// The expression as a source list token, as it would be parsed back.
  var serialized: String {
    switch self {
    case .wildcard: "*"
    case .scheme(let scheme): "\(scheme):"
    case .host(let source): source.serialized
    case .keyword(let keyword): keyword.rawValue
    case .nonce(let value): "'nonce-\(value)'"
    case .hash(let algorithm, let value): "'\(algorithm.rawValue)-\(value)'"
    }
  }

  /// Whether this is a `scheme-source` or a `host-source`.
  var isSchemeOrHost: Bool {
    switch self {
    case .scheme, .host: true
    default: false
    }
  }
}

extension CSPHostSource {
  /// `[ scheme-part "://" ] host-part [ ":" port-part ] [ path-part ]`.
  var serialized: String {
    let schemePart = scheme.map { "\($0)://" } ?? ""
    let portPart = port.map { ":\($0)" } ?? ""
    return schemePart + host + portPart + path
  }

  /// Whether the host part starts with `*`.
  var hasWildcardHost: Bool { host.hasPrefix("*") }

  /// Whether the port part is `*`.
  var hasWildcardPort: Bool { port == "*" }
}

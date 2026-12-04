/// Matching a request's nonce and integrity metadata against a source list (sections 6.7.2.3
/// and 6.7.2.4).
enum CSPMetadataMatching {
  /// https://w3c.github.io/webappsec-csp/#match-nonce-to-source-list
  static func nonceMatches(_ nonce: String, _ sourceList: [CSPSourceExpression]) -> Bool {
    guard !nonce.isEmpty else { return false }

    return sourceList.contains(.nonce(nonce))
  }

  /// Whether the request's integrity metadata is a non-empty subset of the list's hashes.
  ///
  /// https://w3c.github.io/webappsec-csp/#match-integrity-metadata-to-source-list
  static func integrityMatches(_ metadata: String, _ sourceList: [CSPSourceExpression]) -> Bool {
    let hashes: [(CSPHashAlgorithm, String)] = sourceList.compactMap { expression in
      guard case .hash(let algorithm, let value) = expression else { return nil }

      return (algorithm, value)
    }
    guard !hashes.isEmpty else { return false }

    let sources = integritySources(metadata)
    guard !sources.isEmpty else { return false }

    return sources.allSatisfy { source in
      hashes.contains { $0.0 == source.0 && $0.1 == source.1 }
    }
  }

  /// Subresource Integrity's "parse metadata": each whitespace-separated token that names a
  /// known algorithm, as the algorithm and the base64 value, options after `?` dropped.
  ///
  /// https://w3c.github.io/webappsec-subresource-integrity/#parse-metadata
  static func integritySources(_ metadata: String) -> [(CSPHashAlgorithm, String)] {
    ASCII.splitOnWhitespace(metadata).compactMap { token in
      let expression = token.split(separator: "?", maxSplits: 1, omittingEmptySubsequences: false)[
        0]
      guard let dash = expression.firstIndex(of: "-") else { return nil }
      guard let algorithm = CSPHashAlgorithm(rawValue: expression[..<dash].lowercased()) else {
        return nil
      }

      return (algorithm, String(expression[expression.index(after: dash)...]))
    }
  }
}

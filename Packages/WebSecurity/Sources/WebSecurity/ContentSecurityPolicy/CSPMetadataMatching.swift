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

    let sources = IntegrityMetadata.parse(metadata)
    guard !sources.isEmpty else { return false }

    return sources.allSatisfy { source in
      hashes.contains { $0.0 == source.algorithm && $0.1 == source.value }
    }
  }
}

import CryptoKit

/// The digest algorithms a hash source or integrity metadata names, weakest first.
///
/// https://w3c.github.io/webappsec-csp/#grammardef-hash-algorithm
public enum CSPHashAlgorithm: String, Sendable, Hashable, CaseIterable, Comparable {
  case sha256
  case sha384
  case sha512

  /// Whether `left` is the weaker algorithm.
  public static func < (left: CSPHashAlgorithm, right: CSPHashAlgorithm) -> Bool {
    left.digestLength < right.digestLength
  }

  /// The digest of `bytes`, through CryptoKit.
  public func digest(_ bytes: [UInt8]) -> [UInt8] {
    switch self {
    case .sha256: Array(SHA256.hash(data: bytes))
    case .sha384: Array(SHA384.hash(data: bytes))
    case .sha512: Array(SHA512.hash(data: bytes))
    }
  }

  private var digestLength: Int {
    switch self {
    case .sha256: SHA256.byteCount
    case .sha384: SHA384.byteCount
    case .sha512: SHA512.byteCount
    }
  }
}

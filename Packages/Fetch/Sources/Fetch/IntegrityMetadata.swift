import CryptoKit
import Foundation

/// Subresource Integrity's metadata: the hashes a request's `integrity` gives, and whether a
/// body matches them.
///
/// https://w3c.github.io/webappsec-subresource-integrity/#integrity-metadata
enum IntegrityMetadata {
  /// A hash algorithm SRI knows, weakest first.
  enum Algorithm: Int, Comparable {
    case sha256
    case sha384
    case sha512

    init?(token: String) {
      switch HTTPByte.lowercased(token) {
      case "sha256": self = .sha256
      case "sha384": self = .sha384
      case "sha512": self = .sha512
      default: return nil
      }
    }

    static func < (left: Algorithm, right: Algorithm) -> Bool { left.rawValue < right.rawValue }

    func digest(_ bytes: [UInt8]) -> [UInt8] {
      switch self {
      case .sha256: Array(SHA256.hash(data: bytes))
      case .sha384: Array(SHA384.hash(data: bytes))
      case .sha512: Array(SHA512.hash(data: bytes))
      }
    }
  }

  /// One hash: its algorithm and its base64 value.
  struct Item: Equatable {
    var algorithm: Algorithm
    var value: String
  }

  /// "Parse metadata": each whitespace-separated hash expression whose algorithm is known,
  /// options after `?` dropped. The value is everything after the first `-`, so a base64url
  /// value keeps its hyphens.
  ///
  /// https://w3c.github.io/webappsec-subresource-integrity/#parse-metadata
  static func parse(_ metadata: String) -> [Item] {
    let asciiWhitespace: Set<Unicode.Scalar> = ["\t", "\n", "\u{0C}", "\r", " "]
    return metadata.unicodeScalars.split(whereSeparator: asciiWhitespace.contains).compactMap {
      let expression = $0.split(separator: "?", omittingEmptySubsequences: false)[0]
      let parts = expression.split(separator: "-", maxSplits: 1, omittingEmptySubsequences: false)
      guard let algorithm = Algorithm(token: HTTPByte.string(parts[0])) else { return nil }
      return Item(algorithm: algorithm, value: parts.count > 1 ? HTTPByte.string(parts[1]) : "")
    }
  }

  /// "Get the strongest metadata from set": the items of the strongest algorithm present.
  ///
  /// https://w3c.github.io/webappsec-subresource-integrity/#get-the-strongest-metadata
  static func strongest(_ items: [Item]) -> [Item] {
    guard let strongest = items.map(\.algorithm).max() else { return [] }
    return items.filter { $0.algorithm == strongest }
  }

  /// "Do bytes match metadataList": true with no hash this knows, and otherwise when one of
  /// the strongest algorithm's values is the body's digest. A value is compared in base64 or
  /// base64url, padded or not, as browsers do.
  ///
  /// https://w3c.github.io/webappsec-subresource-integrity/#does-response-match-metadatalist
  static func matches(_ bytes: [UInt8], metadata: String) -> Bool {
    let items = strongest(parse(metadata))
    guard let algorithm = items.first?.algorithm else { return true }
    let actual = normalized(Data(algorithm.digest(bytes)).base64EncodedString())
    return items.contains { normalized($0.value) == actual }
  }

  /// A base64 or base64url value in one form: base64url's alphabet, no padding.
  private static func normalized(_ value: String) -> String {
    var result = value
    while result.hasSuffix("=") { result.removeLast() }
    return result.replacing("+", with: "-").replacing("/", with: "_")
  }
}

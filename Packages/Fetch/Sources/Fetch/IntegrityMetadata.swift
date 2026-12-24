import CryptoKit
import Foundation
import Infra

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
      switch token.asciiLowercased() {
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

  /// "Parse metadata": each whitespace-separated hash expression whose algorithm is known and
  /// whose value is base64 or base64url, options after `?` dropped. The value is everything
  /// after the first `-`, so a base64url value keeps its hyphens. An expression with an empty
  /// or malformed value is dropped, as browsers do, so metadata with no valid item is none
  /// (see the decision).
  ///
  /// https://w3c.github.io/webappsec-subresource-integrity/#parse-metadata
  static func parse(_ metadata: String) -> [Item] {
    expressions(metadata).compactMap { expression in
      guard let algorithm = Algorithm(token: expression.algorithm), isBase64(expression.value)
      else { return nil }
      return Item(algorithm: algorithm, value: expression.value)
    }
  }

  /// Whether the value is base64 or base64url, padded or not.
  private static func isBase64(_ value: String) -> Bool {
    guard !value.isEmpty, !value.unicodeScalars.contains(where: \.isASCIIWhitespace) else {
      return false
    }
    let standard = value.replacing("-", with: "+").replacing("_", with: "/")
    return ForgivingBase64.decode(standard) != nil
  }

  /// Whether the metadata has an item that integrity checks look at: a valid hash or an
  /// Ed25519 key. Metadata with neither counts as none.
  static func hasValidItem(_ metadata: String) -> Bool {
    !parse(metadata).isEmpty || !signatureKeys(metadata).isEmpty
  }

  /// The Ed25519 public keys among the metadata's signature expressions (`ed25519-` and a
  /// base64 key), each as written and as its 32 bytes. One whose value is not such a key is
  /// left out.
  ///
  /// https://wicg.github.io/signature-based-sri/#parsing
  static func signatureKeys(_ metadata: String) -> [SignatureKey] {
    expressions(metadata).compactMap { expression in
      guard expression.algorithm.asciiLowercased() == "ed25519",
        let key = Data(base64Encoded: expression.value), key.count == 32
      else { return nil }
      return SignatureKey(value: expression.value, bytes: Array(key))
    }
  }

  /// One Ed25519 public key from the metadata.
  struct SignatureKey: Equatable {
    var value: String
    var bytes: [UInt8]
  }

  /// Each whitespace-separated expression's algorithm and value, its options after `?`
  /// dropped. The value is everything after the first `-`, so a base64url value keeps its
  /// hyphens.
  private static func expressions(_ metadata: String) -> [(algorithm: String, value: String)] {
    metadata.unicodeScalars.split(whereSeparator: \.isASCIIWhitespace).map {
      let expressionAndOptions = HTTPByte.string($0)
      let expression = expressionAndOptions.strictlySplit(on: "?")[0]
      let parts = expression.unicodeScalars.split(
        separator: "-", maxSplits: 1, omittingEmptySubsequences: false)
      return (HTTPByte.string(parts[0]), parts.count > 1 ? HTTPByte.string(parts[1]) : "")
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

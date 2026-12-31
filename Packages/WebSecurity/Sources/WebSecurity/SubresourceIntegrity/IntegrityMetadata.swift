import Foundation
import Infra

/// Subresource Integrity's metadata: the hashes a request's `integrity` gives, and whether a
/// body matches them. Content Security Policy reads it to match hash sources, and Fetch to
/// check a response.
///
/// https://w3c.github.io/webappsec-subresource-integrity/#integrity-metadata
public enum IntegrityMetadata {
  /// One hash: its algorithm and its base64 value.
  public struct Item: Sendable, Hashable {
    public var algorithm: CSPHashAlgorithm
    public var value: String

    public init(algorithm: CSPHashAlgorithm, value: String) {
      self.algorithm = algorithm
      self.value = value
    }
  }

  /// "Parse metadata": each whitespace-separated hash expression whose algorithm is known and
  /// whose value is base64 or base64url, options after `?` dropped. The value is everything
  /// after the first `-`, so a base64url value keeps its hyphens. An expression with an empty
  /// or malformed value is dropped, as browsers do, so metadata with no valid item is none
  /// (see Fetch's decision).
  ///
  /// https://w3c.github.io/webappsec-subresource-integrity/#parse-metadata
  public static func parse(_ metadata: String) -> [Item] {
    expressions(metadata).compactMap { expression in
      guard let algorithm = CSPHashAlgorithm(rawValue: expression.algorithm.asciiLowercased()),
        isBase64(expression.value)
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
  public static func hasValidItem(_ metadata: String) -> Bool {
    !parse(metadata).isEmpty || !signatureKeys(metadata).isEmpty
  }

  /// The Ed25519 public keys among the metadata's signature expressions (`ed25519-` and a
  /// base64 key), each as written and as its 32 bytes. One whose value is not such a key is
  /// left out.
  ///
  /// https://wicg.github.io/signature-based-sri/#parsing
  public static func signatureKeys(_ metadata: String) -> [SignatureKey] {
    expressions(metadata).compactMap { expression in
      guard expression.algorithm.asciiLowercased() == "ed25519",
        let key = Data(base64Encoded: expression.value), key.count == 32
      else { return nil }
      return SignatureKey(value: expression.value, bytes: Array(key))
    }
  }

  /// One Ed25519 public key from the metadata.
  public struct SignatureKey: Sendable, Hashable {
    public var value: String
    public var bytes: [UInt8]

    public init(value: String, bytes: [UInt8]) {
      self.value = value
      self.bytes = bytes
    }
  }

  /// Each whitespace-separated expression's algorithm and value, its options after `?`
  /// dropped. The value is everything after the first `-`, so a base64url value keeps its
  /// hyphens.
  private static func expressions(_ metadata: String) -> [(algorithm: String, value: String)] {
    metadata.splitOnASCIIWhitespace().map { expressionAndOptions in
      let expression = expressionAndOptions.strictlySplit(on: "?")[0]
      let parts = expression.unicodeScalars.split(
        separator: "-", maxSplits: 1, omittingEmptySubsequences: false)
      return (String(parts[0]), parts.count > 1 ? String(parts[1]) : "")
    }
  }

  /// "Get the strongest metadata from set": the items of the strongest algorithm present.
  ///
  /// https://w3c.github.io/webappsec-subresource-integrity/#get-the-strongest-metadata
  public static func strongest(_ items: [Item]) -> [Item] {
    guard let strongest = items.map(\.algorithm).max() else { return [] }
    return items.filter { $0.algorithm == strongest }
  }

  /// "Do bytes match metadataList": true with no hash this knows, and otherwise when one of
  /// the strongest algorithm's values is the body's digest. A value is compared in base64 or
  /// base64url, padded or not, as browsers do.
  ///
  /// https://w3c.github.io/webappsec-subresource-integrity/#does-response-match-metadatalist
  public static func matches(_ bytes: [UInt8], metadata: String) -> Bool {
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

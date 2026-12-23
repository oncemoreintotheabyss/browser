import CryptoKit
import Foundation
import WebSecurity

/// Signature-based SRI's server-initiated signature check: every signature the response's
/// `Signature-Input` gives in SRI's profile must verify, with the Ed25519 public key its
/// `keyid` names, over its signature base. A signature outside the profile is ignored.
///
/// https://wicg.github.io/signature-based-sri/#verification-of-signature-assertions
struct ResponseSignatures {
  let request: Request
  let response: Response

  /// The public keys of the signatures that verified, or nil when one failed. A response
  /// without `Signature-Input` has none, and passes.
  func verifiedKeys(now: Date = Date()) -> [[UInt8]]? {
    guard let inputField = response.headerList.get("Signature-Input") else { return [] }
    guard let inputs = StructuredField.Dictionary(parsing: inputField),
      let signatures = response.headerList.get("Signature").flatMap(
        StructuredField.Dictionary.init(parsing:))
    else { return nil }
    guard hasEnforceableDigest else { return nil }
    var keys: [[UInt8]] = []
    for input in inputs.members {
      guard let signature = signatures[input.key], let profiled = Profiled(input.value) else {
        continue
      }
      guard verifies(profiled, signature: signature, now: now) else { return nil }
      keys.append(profiled.key)
    }
    return keys
  }

  /// Whether the response's `Unencoded-Digest` parses and names `sha-256` or `sha-512`.
  ///
  /// https://wicg.github.io/signature-based-sri/#enforceable-digest
  private var hasEnforceableDigest: Bool {
    guard let field = response.headerList.get("Unencoded-Digest"),
      let dictionary = StructuredField.Dictionary(parsing: field)
    else { return false }
    return dictionary.members.contains { $0.key == "sha-256" || $0.key == "sha-512" }
  }

  private func verifies(
    _ profiled: Profiled,
    signature: StructuredField.Member,
    now: Date
  ) -> Bool {
    if let expires = profiled.expires, expires < Int64(now.timeIntervalSince1970) {
      return false
    }
    guard case .item(let item) = signature, case .byteSequence(let bytes) = item.value,
      let base = SignatureBase(request: request, response: response).base(
        for: profiled.components),
      let key = try? Curve25519.Signing.PublicKey(rawRepresentation: profiled.key)
    else { return false }
    return key.isValidSignature(bytes, for: Data(base.utf8))
  }

  /// A `Signature-Input` member in SRI's profile: its components include
  /// `"unencoded-digest";sf`, its `keyid` is a base64 Ed25519 public key, its `tag` is
  /// `ed25519-integrity`, and it has no `alg`.
  ///
  /// https://wicg.github.io/signature-based-sri/#profile
  struct Profiled {
    let components: StructuredField.InnerList
    let key: [UInt8]
    let expires: Int64?

    init?(_ member: StructuredField.Member) {
      guard case .innerList(let components) = member else { return nil }
      let digest = StructuredField.Item(
        .string("unencoded-digest"),
        parameters: StructuredField.Parameters([.init(key: "sf", value: .boolean(true))]))
      let parameters = components.parameters
      guard components.items.contains(digest), parameters["alg"] == nil,
        parameters["tag"] == .string("ed25519-integrity"),
        case .string(let keyID) = parameters["keyid"],
        let key = Data(base64Encoded: keyID), key.count == 32
      else { return nil }
      self.components = components
      self.key = Array(key)
      if case .integer(let expires) = parameters["expires"] {
        self.expires = expires
      } else {
        self.expires = nil
      }
    }
  }
}

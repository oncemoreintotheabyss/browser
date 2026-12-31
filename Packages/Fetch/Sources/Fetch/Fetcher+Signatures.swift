import WebSecurity

extension Fetcher {
  /// Signature-based SRI, after the integrity and `Unencoded-Digest` checks, when the request
  /// has integrity metadata or the response an `Unencoded-Digest`: every signature in SRI's
  /// profile the response gives must verify (server-initiated), and when the metadata names
  /// Ed25519 public keys, one of them must have signed it (client-initiated). Otherwise the
  /// response is a network error.
  ///
  /// https://wicg.github.io/signature-based-sri/#monkey-patch-fetch
  static func checkSignatures(_ response: Response, for request: Request) -> Response {
    guard !response.isNetworkError else { return response }
    let internalResponse = response.unfiltered
    guard
      !request.integrityMetadata.isEmpty
        || internalResponse.headerList.get("Unencoded-Digest") != nil
    else { return response }
    let signatures = ResponseSignatures(request: request, response: internalResponse)
    guard let verified = signatures.verifiedKeys() else {
      return .networkError("a response signature does not verify")
    }
    let keys = IntegrityMetadata.signatureKeys(request.integrityMetadata)
    guard keys.isEmpty || keys.contains(where: { verified.contains($0.bytes) }) else {
      return .networkError("no integrity signature verifies with the metadata's public keys")
    }
    return response
  }

  /// "Append the `Accept-Signature` header": for each Ed25519 public key the request's
  /// integrity metadata names, a member asking for an SRI signature with that key, unless
  /// the request already has the header.
  ///
  /// https://wicg.github.io/signature-based-sri/#abstract-opdef-append-the-accept-signature-header
  static func appendAcceptSignature(to request: inout Request) {
    guard !request.headerList.contains("Accept-Signature") else { return }
    let named = IntegrityMetadata.signatureKeys(request.integrityMetadata)
    var keys: [IntegrityMetadata.SignatureKey] = []
    for key in named where !keys.contains(key) { keys.append(key) }
    guard !keys.isEmpty else { return }
    let members = keys.enumerated().map { index, key in
      "sig\(index)=(\"unencoded-digest\";sf);keyid=\"\(key.value)\";tag=\"ed25519-integrity\""
    }
    request.headerList.append(name: "Accept-Signature", value: members.joined(separator: ", "))
  }
}

import Testing
import WebURL

@testable import Fetch

/// Signature-based SRI's checks, on the signed response of web-platform-tests'
/// `subresource-integrity/signatures/tentative/server-initiated.window.js`, made with RFC
/// 9421's Ed25519 test key. `WPTSubresourceIntegrityTests` runs upstream's files.
@Suite struct ResponseSignaturesTests {
  static let key = "JrQLj5P/89iXES9+vFgrIy29clF9CC/oPPsw3c5D0bs="
  static let otherKey = "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
  static let validSignature =
    "signature=:SbCdPUyjc0IBJjFbVRWs81ucEUcFz87b37nQ63d6kDW+/JvDmET6O5cSdwlddePvlwemLdaWFuY6pQGO+hrkAg==:"
  static let invalidSignature = "signature=:" + String(repeating: "A", count: 86) + "==:"

  static func response(signature: String?) -> Response {
    var response = Response(status: 200)
    response.headerList.append(
      name: "Unencoded-Digest", value: "sha-256=:X48E9qOokqqrvdts8nOJRJN3OWDUoyWxBf7kbu9DBPE=:")
    if let signature {
      response.headerList.append(name: "Signature", value: signature)
      response.headerList.append(
        name: "Signature-Input",
        value: "signature=(\"unencoded-digest\";sf);keyid=\"\(key)\";tag=\"ed25519-integrity\"")
    }
    response.body = .bytes(Array("{\"hello\": \"world\"}".utf8))
    return response
  }

  static func request(integrity: String = "") -> Request {
    var request = Request(url: WebURL("https://example.test/resource")!)
    request.integrityMetadata = integrity
    return request
  }

  @Test(arguments: [(validSignature, false), (invalidSignature, true)])
  func blocksAResponseWhoseSignatureDoesNotVerify(signature: String, isBlocked: Bool) {
    let checked = Fetcher.checkSignatures(
      Self.response(signature: signature), for: Self.request())
    #expect(checked.isNetworkError == isBlocked)
  }

  @Test(arguments: [
    (Optional(validSignature), "ed25519-\(key)", false),
    (Optional(validSignature), "ed25519-\(otherKey)", true),
    (Optional(validSignature), "ed25519-\(otherKey) ed25519-\(key)", false),
    (Optional(validSignature), "ed25519-???", false),
    (nil, "ed25519-\(key)", true),
  ])
  func integrityKeysNeedASignatureMadeWithOneOfThem(
    signature: String?, integrity: String, isBlocked: Bool
  ) {
    let checked = Fetcher.checkSignatures(
      Self.response(signature: signature), for: Self.request(integrity: integrity))
    #expect(checked.isNetworkError == isBlocked)
  }

  @Test func theRequestAsksForASignatureWithEachIntegrityKey() {
    var request = Self.request(integrity: "ed25519-\(Self.key) sha256-abc ed25519-\(Self.otherKey)")
    Fetcher.appendAcceptSignature(to: &request)

    #expect(
      request.headerList.get("Accept-Signature")
        == "sig0=(\"unencoded-digest\";sf);keyid=\"\(Self.key)\";tag=\"ed25519-integrity\", "
        + "sig1=(\"unencoded-digest\";sf);keyid=\"\(Self.otherKey)\";tag=\"ed25519-integrity\"")
  }
}

import WebSecurity

extension Fetcher {
  /// The tentative `Unencoded-Digest` check, after main fetch's integrity step: a response
  /// whose `Unencoded-Digest` dictionary gives a digest of a known algorithm that does not
  /// match its body, read whole once content codings are removed, is a network error. An
  /// unknown algorithm, or a field that does not parse, is ignored. A response that passes
  /// carries the bytes it was checked with, as web-platform-tests'
  /// `subresource-integrity/unencoded-digest/tentative/` expects.
  static func checkUnencodedDigest(_ response: Response) async -> Response {
    guard !response.isNetworkError else { return response }
    var internalResponse = response.unfiltered
    guard let value = internalResponse.headerList.get("Unencoded-Digest"),
      let dictionary = StructuredField.Dictionary(parsing: value)
    else { return response }
    let digests = dictionary.members.compactMap(expectedDigest)
    guard !digests.isEmpty else { return response }
    let bytes: [UInt8]
    do {
      bytes = try await internalResponse.body?.allBytes() ?? []
    } catch {
      return .networkError(error as? NetworkError ?? NetworkError(.other, "\(error)"))
    }
    guard digests.allSatisfy({ $0.algorithm.digest(bytes) == $0.digest }) else {
      return .networkError("the body does not match its Unencoded-Digest")
    }
    if internalResponse.body != nil { internalResponse.body = .bytes(bytes) }
    guard response.internalResponse != nil else { return internalResponse }
    return Response(filtering: internalResponse, as: response.type)
  }

  /// A dictionary member naming a digest algorithm (RFC 9530's `sha-256` or `sha-512`) and a
  /// byte sequence; nil for anything else.
  private static func expectedDigest(
    _ member: StructuredField.DictionaryMember
  ) -> (algorithm: IntegrityMetadata.Algorithm, digest: [UInt8])? {
    guard case .item(let item) = member.value, case .byteSequence(let digest) = item.value
    else { return nil }
    switch member.key {
    case "sha-256": return (.sha256, digest)
    case "sha-512": return (.sha512, digest)
    default: return nil
    }
  }
}

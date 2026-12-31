import WebSecurity

extension Fetcher {
  /// Main fetch step 22: with integrity metadata, the body is read in full and checked
  /// before the response is handed on. An opaque response or a null body is a network error,
  /// and so is a body that does not match or cannot be read. A response that passes carries
  /// the bytes it was checked with. Metadata with no valid item counts as none, as browsers
  /// have it (see the decision), so it fails no response.
  ///
  /// https://fetch.spec.whatwg.org/#concept-main-fetch
  static func checkIntegrity(_ response: Response, for request: Request) async -> Response {
    guard IntegrityMetadata.hasValidItem(request.integrityMetadata), !response.isNetworkError
    else { return response }
    var internalResponse = response.unfiltered
    guard request.responseTainting != .opaque, let body = internalResponse.body else {
      return .networkError("integrity metadata needs a response body that is not opaque")
    }
    let bytes: [UInt8]
    do {
      bytes = try await body.allBytes()
    } catch {
      return .networkError(error as? NetworkError ?? NetworkError(.other, "\(error)"))
    }
    guard IntegrityMetadata.matches(bytes, metadata: request.integrityMetadata) else {
      return .networkError("the body does not match the integrity metadata")
    }
    internalResponse.body = .bytes(bytes)
    guard response.internalResponse != nil else { return internalResponse }
    return Response(filtering: internalResponse, as: response.type)
  }
}

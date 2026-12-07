extension Fetcher {
  /// "HTTP-network fetch": the network, then the response's cookies and HSTS policy, then its
  /// content codings decoded. The connection, its timing info, and the request body's transmission are the
  /// `HTTPNetwork`'s.
  ///
  /// https://fetch.spec.whatwg.org/#concept-http-network-fetch
  func httpNetworkFetch(_ request: Request, includeCredentials: Bool) async -> Response {
    let response: Response
    do {
      response = try await network.send(request)
    } catch let error as NetworkError {
      return .networkError(error)
    } catch {
      return .networkError(NetworkError(.other, String(describing: error)))
    }
    // Store the response's cookies, on every redirect hop.
    if includeCredentials { await storeSetCookies(of: response, for: request) }
    await storeStrictTransportSecurity(of: response, for: request)
    return Self.handlingContentCodings(of: response)
  }

  /// "Handle content codings" on every piece of the body as it arrives: codings
  /// that are not all supported leave the body as it is; data that does not decode is a
  /// network error, or an error from the body stream once the response has been handed on.
  /// `Content-Encoding` stays in the header list, as the standard says.
  ///
  /// https://fetch.spec.whatwg.org/#handle-content-codings
  static func handlingContentCodings(of response: Response) -> Response {
    let values = response.headerList.getDecodeAndSplit("Content-Encoding")
    guard let body = response.body, let codings = ContentCoding.supported(values) else {
      return response
    }
    var decoded = response
    do throws(ContentDecodingFailure) {
      switch body {
      case .bytes(let bytes):
        let chain = try ContentDecoderChain(codings)
        decoded.body = .bytes(try chain.decode(bytes) + chain.finish())
      case .stream(let stream):
        decoded.body = .stream(try DecodingBodyReader(stream, codings: codings).stream)
      }
    } catch {
      return .networkError(NetworkError(.badServerResponse, error.description))
    }
    return decoded
  }
}

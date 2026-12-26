extension Fetcher {
  /// "HTTP-network fetch": the network, then the response's cookies and HSTS policy, then its
  /// content codings decoded. The connection, its timing info, and the request body's transmission are the
  /// `HTTPNetwork`'s.
  ///
  /// https://fetch.spec.whatwg.org/#concept-http-network-fetch
  func httpNetworkFetch(_ request: Request, includeCredentials: Bool) async -> Response {
    let response: Response
    do {
      response =
        request.mode == .webSocket
        ? try await Self.obtainWebSocketConnection(request)
        : try await network.send(request)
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
  /// that are not all supported leave the body as it is; data that does not decode is an
  /// error from the body when it is read, whether it arrived as bytes or as a stream, so the
  /// response itself is handed on (#1410). `Content-Encoding` stays in the header list, as the
  /// standard says.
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
      let failure = NetworkError(.badServerResponse, error.description)
      decoded.body = .stream(AsyncThrowingStream { throw failure })
    }
    return decoded
  }
}

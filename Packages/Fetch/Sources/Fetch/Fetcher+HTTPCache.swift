extension Fetcher {
  /// HTTP-network-or-cache fetch from "set httpCache to the result of determining the HTTP
  /// cache partition" to storing the response: a stored response if it may be used as it is,
  /// else the network, with a conditional request when a stored response needs validation.
  ///
  /// A stale-while-revalidate response is served at once to a request with a client in the
  /// default cache mode, and validated in the background; without a client it is validated
  /// like any stale one, as the standard says. A network error is not stored; when it answers
  /// a validation, the partition may serve the stored response stale instead (RFC 9111 section
  /// 4.2.4), which the standard leaves to the cache.
  ///
  /// https://fetch.spec.whatwg.org/#concept-http-network-or-cache-fetch
  func cacheOrNetworkFetch(_ httpRequest: inout Request, includeCredentials: Bool) async
    -> Response
  {
    guard let httpCache else {
      httpRequest.cacheMode = .noStore
      return await httpNetworkFetch(httpRequest, includeCredentials: includeCredentials)
    }
    let mode = httpRequest.cacheMode
    var storedResponse: StoredResponse?
    if mode != .noStore, mode != .reload,
      let stored = await httpCache.storedResponse(for: httpRequest)
    {
      switch await use(stored, &httpRequest, includeCredentials: includeCredentials) {
      case .answer(let response): return response
      case .network(let validating): storedResponse = validating
      }
    }
    if mode == .onlyIfCached {
      return .networkError("nothing is cached, and the cache mode is \"only-if-cached\"")
    }
    let forwardResponse = await httpNetworkFetch(
      httpRequest, includeCredentials: includeCredentials)
    if forwardResponse.isNetworkError {
      guard let storedResponse, forwardResponse.networkError?.kind != .cancelled,
        let stale = await httpCache.responseAfterNetworkError(
          validating: storedResponse, for: httpRequest)
      else { return forwardResponse }
      return stale
    }
    if !httpRequest.method.isSafe, (200...399).contains(forwardResponse.status) {
      await httpCache.invalidate(for: httpRequest, response: forwardResponse)
      storedResponse = nil
    }
    if let storedResponse, forwardResponse.status == 304 {
      return await httpCache.freshen(storedResponse, with: forwardResponse, for: httpRequest)
    }
    if mode == .noStore { return forwardResponse }
    return await httpCache.store(forwardResponse, for: httpRequest)
  }

  /// What to do with a stored response: answer with it (or with what it led to), or go to the
  /// network, validating it or not.
  private enum StoredUse {
    case answer(Response)
    case network(validating: StoredResponse?)
  }

  /// A stored part is completed; a stale-while-revalidate response is served and validated in
  /// the background; a response that needs validation gets validators; any other is used.
  private func use(
    _ stored: StoredResponse,
    _ httpRequest: inout Request,
    includeCredentials: Bool
  ) async -> StoredUse {
    let mode = httpRequest.cacheMode
    if let range = stored.rangeToRequest {
      guard mode != .onlyIfCached else {
        return .answer(
          .networkError("only part is cached, and the cache mode is \"only-if-cached\""))
      }
      let whole = await completeStoredPart(stored, range: range, httpRequest, includeCredentials)
      return whole.map(StoredUse.answer) ?? .network(validating: nil)
    }
    if stored.needsValidation, stored.isStaleWhileRevalidate, mode == .default,
      httpRequest.client != nil
    {
      revalidateInBackground(httpRequest, stored, includeCredentials: includeCredentials)
      return .answer(stored.response)
    }
    let revalidates = stored.needsValidation && mode != .forceCache && mode != .onlyIfCached
    guard revalidates else { return .answer(stored.response) }
    Self.appendValidators(of: stored.response, to: &httpRequest)
    return .network(validating: stored)
  }

  /// Asks the server for the rest of a stored part (RFC 9111 section 3.4), with `If-Range` so
  /// a changed resource comes back whole, and has the cache combine a 206 with the part. Nil
  /// when the answer does not complete it, and the request then goes out as usual.
  private func completeStoredPart(
    _ stored: StoredResponse,
    range: String,
    _ httpRequest: Request,
    _ includeCredentials: Bool
  ) async -> Response? {
    guard let httpCache else { return nil }
    var request = httpRequest
    request.headerList.set(name: "Range", value: range)
    request.headerList.set(name: "Accept-Encoding", value: "identity")
    // If-Range takes a strong validator: an ETag that is not weak, else Last-Modified.
    let headers = stored.response.headerList
    let etag = headers.get("ETag").flatMap { $0.hasPrefix("W/") ? nil : $0 }
    if let validator = etag ?? headers.get("Last-Modified") {
      request.headerList.set(name: "If-Range", value: validator)
    }
    let response = await httpNetworkFetch(request, includeCredentials: includeCredentials)
    switch response.status {
    case 206 where !response.isNetworkError:
      return await httpCache.complete(stored, with: response, for: request)
    case 200 where !response.isNetworkError:
      return await httpCache.store(response, for: httpRequest)
    default:
      return nil
    }
  }

  /// Validates a stale-while-revalidate response after it has been served: a conditional
  /// request whose 304 freshens it, or whose new response is stored, its body read to the end
  /// so it is.
  ///
  /// https://fetch.spec.whatwg.org/#concept-http-network-or-cache-fetch
  private func revalidateInBackground(
    _ httpRequest: Request,
    _ stored: StoredResponse,
    includeCredentials: Bool
  ) {
    guard let httpCache else { return }
    var request = httpRequest
    Self.appendValidators(of: stored.response, to: &request)
    Task.detached { [self, request] in
      let response = await httpNetworkFetch(request, includeCredentials: includeCredentials)
      if response.isNetworkError { return }
      if response.status == 304 {
        _ = await httpCache.freshen(stored, with: response, for: request)
        return
      }
      let passedOn = await httpCache.store(response, for: request)
      _ = try? await passedOn.body?.allBytes()
    }
  }

  /// The conditional request headers for a stored response that needs validation: its
  /// `ETag` as `If-None-Match`, and its `Last-Modified` as `If-Modified-Since`.
  ///
  /// https://www.rfc-editor.org/rfc/rfc9111#section-4.3.1
  static func appendValidators(of storedResponse: Response, to request: inout Request) {
    if let etag = storedResponse.headerList.get("ETag") {
      request.headerList.append(name: "If-None-Match", value: etag)
    }
    if let lastModified = storedResponse.headerList.get("Last-Modified") {
      request.headerList.append(name: "If-Modified-Since", value: lastModified)
    }
  }
}

extension Fetcher {
  /// "HTTP-network fetch": the network, then the response's cookies. The connection, its
  /// timing info, and the request body's transmission are the `HTTPNetwork`'s.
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
    return response
  }
}

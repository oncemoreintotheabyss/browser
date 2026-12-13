extension Fetcher {
  /// HTTP-network-or-cache fetch's `Authorization` step, under includeCredentials: unless the
  /// request has the header, the origin's authentication entry, or on an authentication fetch
  /// the URL's credentials (or the ones prompted for). The entry gives way to the URL's
  /// credentials when the use-URL-credentials flag is set. Returns the credential sent.
  ///
  /// https://fetch.spec.whatwg.org/#concept-http-network-or-cache-fetch
  func appendAuthorization(_ request: inout Request, isAuthenticationFetch: Bool)
    -> ServerCredential?
  {
    guard !request.headerList.contains("Authorization") else { return nil }
    let urlCredential = request.promptedCredential ?? ServerCredential(url: request.currentURL)
    var credential: ServerCredential?
    if let entry = authenticationEntries?.credential(for: request.currentURL),
      !request.usesURLCredentials || urlCredential == nil
    {
      credential = entry
    } else if isAuthenticationFetch {
      credential = urlCredential
    }
    if let credential {
      request.headerList.append(name: "Authorization", value: credential.basicAuthorization)
    }
    return credential
  }

  /// HTTP-network-or-cache fetch's 401 steps: when they apply, the request again as an
  /// authentication fetch, with the URL's credentials when the use-URL-credentials flag is set
  /// and this is the first try, else with credentials prompted for. Nil when they do not
  /// apply or the provider gives up, so the 401 is the response.
  ///
  /// https://fetch.spec.whatwg.org/#concept-http-network-or-cache-fetch
  func answerUnauthorized(
    _ response: Response, to request: Request, sent: ServerCredential?,
    isAuthenticationFetch: Bool
  ) async -> Response? {
    guard response.status == 401, request.responseTainting != .cors,
      Self.includesCredentials(request), request.canPromptUser
    else { return nil }
    var retry = request
    if !request.usesURLCredentials || isAuthenticationFetch {
      if Task.isCancelled {
        return .networkError(NetworkError(.cancelled, "the fetch was cancelled"))
      }
      let values = response.headerList.get("WWW-Authenticate").map { [$0] } ?? []
      let challenges = AuthenticationChallenge.parse(values)
      guard
        let credential = await serverCredentials?.credential(
          for: request.currentURL, challenges: challenges, rejected: sent)
      else { return nil }
      retry.promptedCredential = credential
    }
    _ = try? await response.body?.allBytes()
    return await httpNetworkOrCacheFetch(retry, isAuthenticationFetch: true)
  }

  /// HTTP-network-or-cache fetch's last step: an authentication fetch's credential becomes
  /// the origin's authentication entry. Only once it got through, not on a 401, so a refused
  /// credential never replaces a good one. The provider is told the first time, in a task of
  /// its own, so the response does not wait while it saves.
  ///
  /// https://fetch.spec.whatwg.org/#concept-http-network-or-cache-fetch
  func createAuthenticationEntry(
    _ credential: ServerCredential?, for request: Request, response: Response
  ) {
    guard let credential, response.status != 401,
      authenticationEntries?.store(credential, for: request.currentURL) == true,
      let provider = serverCredentials
    else { return }
    let origin = request.currentURL.origin
    Task { await provider.accept(credential, for: origin) }
  }
}

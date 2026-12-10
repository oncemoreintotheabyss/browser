extension HTTP1Client {
  /// How many times a request goes out again for 407s before the last 407 is the response.
  static let maximumProxyAuthenticationAttempts = 5

  /// Sends the request. When a forward proxy answers 407 with a challenge in a scheme this
  /// answers (Digest or Basic), asks the provider for credentials, keeps them as the proxy's
  /// entry, and sends the request again with them, as Fetch's HTTP-network-or-cache fetch does
  /// on a 407 ("prompt the end user as appropriate"); HTTP has the rest. A Digest challenge
  /// whose nonce was only stale is answered again with the same credentials, without asking.
  /// A provider that gives up, or a challenge in no scheme answered, makes the 407 the
  /// response.
  ///
  /// https://fetch.spec.whatwg.org/#concept-http-network-or-cache-fetch
  func send(_ request: Request) async throws(NetworkError) -> Response {
    var sent = try await sendOnce(request)
    guard let authentication = proxyAuthentication else { return sent.response }
    for _ in 0..<Self.maximumProxyAuthenticationAttempts {
      guard let proxy = sent.proxy else { return sent.response }
      guard sent.response.status == 407 else {
        if let credential = sent.credential { await authentication.accept(credential, for: proxy) }
        return sent.response
      }
      guard let answer = await answer(to: sent, from: authentication) else {
        if sent.credential != nil { authentication.forget(proxy) }
        return sent.response
      }
      _ = try? await sent.response.body?.allBytes()
      authentication.store(answer.credential, answering: answer.challenge, for: proxy)
      sent = try await sendOnce(request)
    }
    return sent.response
  }

  /// A 407's strongest challenge answered, and the credential to answer it with: the one just
  /// sent when only the nonce was stale, else the provider's. Nil when there is no challenge
  /// answered or the provider gives up.
  private func answer(
    to sent: ProxiedResponse, from authentication: ProxyAuthentication
  ) async -> (credential: ProxyCredential, challenge: AuthenticationChallenge)? {
    guard let proxy = sent.proxy else { return nil }
    let values = sent.response.headerList.get("Proxy-Authenticate").map { [$0] } ?? []
    let challenges = AuthenticationChallenge.parse(values)
    guard let challenge = AuthenticationChallenge.strongest(in: challenges) else { return nil }
    if challenge.isStale, let credential = sent.credential { return (credential, challenge) }
    let credential = await authentication.provider.credential(
      for: proxy, challenges: challenges, rejected: sent.credential)
    return credential.map { ($0, challenge) }
  }
}

extension HTTP1Client {
  /// How many times a request goes out again for 407s before the last 407 is the response.
  static let maximumProxyAuthenticationAttempts = 5

  /// Sends the request. When a forward proxy answers 407 with a Basic challenge, asks the
  /// provider for credentials, keeps them as the proxy's entry, and sends the request again
  /// with them, as Fetch's HTTP-network-or-cache fetch does on a 407 ("prompt the end user as
  /// appropriate"); HTTP has the rest. A provider that gives up, or a challenge in a scheme
  /// other than Basic, makes the 407 the response.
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
      guard let credential = await newCredential(after: sent, from: authentication) else {
        if sent.credential != nil { authentication.forget(proxy) }
        return sent.response
      }
      _ = try? await sent.response.body?.allBytes()
      authentication.store(credential, for: proxy)
      sent = try await sendOnce(request)
    }
    return sent.response
  }

  /// The provider's answer to a 407 with a Basic challenge; nil for any other.
  private func newCredential(
    after sent: ProxiedResponse, from authentication: ProxyAuthentication
  ) async -> ProxyCredential? {
    guard let proxy = sent.proxy else { return nil }
    let values = sent.response.headerList.get("Proxy-Authenticate").map { [$0] } ?? []
    let challenges = AuthenticationChallenge.parse(values)
    guard challenges.contains(where: { $0.isScheme("Basic") }) else { return nil }
    return await authentication.provider.credential(
      for: proxy, challenges: challenges, rejected: sent.credential)
  }
}

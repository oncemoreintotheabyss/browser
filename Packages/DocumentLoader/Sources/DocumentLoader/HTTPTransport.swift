import WebURL

/// What a transport hands back for a request: the URL the response came from after any
/// redirects, the value of its `Content-Type` headers, and the body.
public struct TransportResponse: Sendable, Equatable {
  /// The final URL, after redirects. It becomes the document's URL.
  public var url: WebURL

  /// Every `Content-Type` header's value, joined by `, ` as a header list's "get" does, or
  /// `nil` when there is none.
  public var contentType: String?

  public var body: [UInt8]

  /// Fetch's "determine nosniff": the response had `X-Content-Type-Options: nosniff`, so MIME
  /// sniffing must not find a scriptable type in it.
  public var isNoSniff: Bool

  public init(url: WebURL, contentType: String?, body: [UInt8], isNoSniff: Bool = false) {
    self.url = url
    self.contentType = contentType
    self.body = body
    self.isNoSniff = isNoSniff
  }
}

/// Fetches `http` and `https` URLs. `FetchTransport`, the Fetch standard's fetch, is the real
/// one; `URLSessionTransport` is the one it replaced; tests use fakes.
public protocol HTTPTransport: Sendable {
  /// Fetches `url` with a `GET`, following redirects. Throws when there is no response at all;
  /// an HTTP error status is still a response.
  func fetch(_ url: WebURL) async throws -> TransportResponse
}

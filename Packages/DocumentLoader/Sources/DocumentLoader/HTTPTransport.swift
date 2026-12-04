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

  public init(url: WebURL, contentType: String?, body: [UInt8]) {
    self.url = url
    self.contentType = contentType
    self.body = body
  }
}

/// Fetches `http` and `https` URLs. `URLSessionTransport` is the real one; a Fetch package
/// will replace it, and tests use a fake that serves fixture files.
public protocol HTTPTransport: Sendable {
  /// Fetches `url` with a `GET`, following redirects. Throws when there is no response at all;
  /// an HTTP error status is still a response.
  func fetch(_ url: WebURL) async throws -> TransportResponse
}

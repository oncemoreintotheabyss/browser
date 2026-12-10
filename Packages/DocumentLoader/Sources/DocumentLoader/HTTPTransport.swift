import Fetch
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

  /// The `Content-Disposition` header's value, or `nil` when there is none: whether the
  /// response asks to be saved rather than shown, and under what name (RFC 6266).
  public var contentDisposition: String?

  /// The HTTP status code. An error status is still a response: a document shows its body, but
  /// a subresource (a script, a stylesheet, an image) treats it as a failed fetch.
  public var status: Int

  /// Every header of the response, in order, for what a document reads from them that the
  /// fields above do not carry: its policy container's `Content-Security-Policy` and
  /// `Referrer-Policy`, say. Empty for a file.
  public var headers: HeaderList

  /// Fetch's URL list: every URL the response went through, the request's first and `url`
  /// last. Mixed Content looks at all of them, not only the final one.
  public var urlList: [WebURL]

  /// `urlList` is `[url]` when it is not given or empty: a response that was not redirected.
  public init(
    url: WebURL,
    contentType: String?,
    body: [UInt8],
    isNoSniff: Bool = false,
    contentDisposition: String? = nil,
    status: Int = 200,
    headers: HeaderList = [],
    urlList: [WebURL] = []
  ) {
    self.url = url
    self.contentType = contentType
    self.body = body
    self.isNoSniff = isNoSniff
    self.contentDisposition = contentDisposition
    self.status = status
    self.headers = headers
    self.urlList = urlList.isEmpty ? [url] : urlList
  }

  /// Fetch's "ok status": 200 to 299.
  public var isOK: Bool { (200...299).contains(status) }
}

/// Fetches `http` and `https` URLs. `FetchTransport`, the Fetch standard's fetch, is the real
/// one; `URLSessionTransport` is the one it replaced; tests use fakes.
public protocol HTTPTransport: Sendable {
  /// Fetches `url` with a `GET`, following redirects. Throws when there is no response at all;
  /// an HTTP error status is still a response.
  func fetch(_ url: WebURL) async throws -> TransportResponse

  /// Fetches `url` with a `GET`, following redirects, handing the body over as it arrives.
  /// Has a default: the whole body as one chunk, after `fetch`.
  func fetchStreaming(_ url: WebURL) async throws -> TransportStream
}

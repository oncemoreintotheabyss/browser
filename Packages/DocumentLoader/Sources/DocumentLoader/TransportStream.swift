import WebURL

/// A response whose body is read as it arrives: what a download writes to
/// disk chunk by chunk, with progress.
public struct TransportStream: Sendable {
  /// The final URL, after redirects.
  public var url: WebURL

  public var contentType: String?

  public var contentDisposition: String?

  /// The `Content-Length`, or `nil` when the server did not say.
  public var expectedLength: Int64?

  /// The body, chunk by chunk. Cancelling the task reading it stops the
  /// fetch.
  public var body: AsyncThrowingStream<[UInt8], any Error>

  /// Fetch's URL list: every URL the response went through, the request's first and `url`
  /// last.
  public var urlList: [WebURL]

  /// `urlList` is `[url]` when it is not given or empty: a response that was not redirected.
  public init(
    url: WebURL,
    contentType: String?,
    contentDisposition: String?,
    expectedLength: Int64?,
    body: AsyncThrowingStream<[UInt8], any Error>,
    urlList: [WebURL] = []
  ) {
    self.url = url
    self.contentType = contentType
    self.contentDisposition = contentDisposition
    self.expectedLength = expectedLength
    self.body = body
    self.urlList = urlList.isEmpty ? [url] : urlList
  }
}

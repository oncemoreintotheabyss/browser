import WebURL

extension HTTPTransport {
  /// Fetches `url`, handing the body over as it arrives. A transport that
  /// cannot stream hands over the whole body as one chunk, after `fetch`.
  public func fetchStreaming(_ url: WebURL) async throws -> TransportStream {
    let response = try await fetch(url)
    let body = response.body
    return TransportStream(
      url: response.url,
      contentType: response.contentType,
      contentDisposition: response.contentDisposition,
      expectedLength: Int64(body.count),
      body: AsyncThrowingStream { continuation in
        continuation.yield(body)
        continuation.finish()
      },
      urlList: response.urlList)
  }
}

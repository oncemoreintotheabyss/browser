import Fetch
import WebURL

/// The loader's transport: the Fetch standard's fetch of a navigation request for the URL,
/// with Fetch following redirects (by the standard's rules, not an HTTP library's) and the
/// HTTP layer that `fetcher` holds (`NetworkFrameworkHTTP` by default).
///
/// A failure throws Fetch's `NetworkError`, whose `kind` says what went wrong (a host not
/// found, a timeout, TLS, no network) for a caller that shows it.
public struct FetchTransport: HTTPTransport {
  public var fetcher: Fetcher

  public init(fetcher: Fetcher = Fetcher()) {
    self.fetcher = fetcher
  }

  public func fetch(_ url: WebURL) async throws -> TransportResponse {
    try await Self.transportResponse(fetcher.fetch(.navigation(to: url)), for: url)
  }

  /// The parts of a response the loader reads; a network error, or a body that fails while
  /// it is read, is thrown as a `NetworkError`.
  static func transportResponse(_ response: Response, for url: WebURL) async throws
    -> TransportResponse
  {
    if response.isNetworkError {
      throw response.networkError ?? NetworkError(.other, "\(url.serialized) could not be fetched")
    }
    let body: [UInt8]
    do {
      body = try await response.body?.allBytes() ?? []
    } catch {
      throw NetworkError(.connectionLost, String(describing: error))
    }
    return TransportResponse(
      url: response.url ?? url,
      contentType: response.contentType,
      body: body,
      isNoSniff: response.isNoSniff,
      contentDisposition: response.headerList.get("Content-Disposition")
    )
  }
}

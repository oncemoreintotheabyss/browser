import Fetch
import Foundation
import WebURL

/// Fetches over the network with an ephemeral `URLSession`: no cookies, no cache, and
/// redirects followed the way `URLSession` follows them. Deliberately small, until the Fetch
/// package replaces it with the standard's fetch (CORS, referrer policy, the HTTP cache).
public struct URLSessionTransport: HTTPTransport {
  /// The request failed before any response arrived, or its URL could not be used.
  public struct Failure: Error, Equatable {
    public var message: String
  }

  public init() {}

  public func fetch(_ url: WebURL) async throws -> TransportResponse {
    guard let requestURL = URL(string: url.serialized) else {
      throw Failure(message: "URLSession cannot represent \(url.serialized)")
    }
    let session = URLSession(configuration: .ephemeral)
    defer { session.finishTasksAndInvalidate() }
    let (data, response) = try await session.data(from: requestURL)
    guard let responseURL = response.url, let finalURL = WebURL(responseURL.absoluteString) else {
      throw Failure(message: "the response to \(url.serialized) has no usable URL")
    }
    let httpResponse = response as? HTTPURLResponse
    return TransportResponse(
      url: finalURL,
      contentType: httpResponse?.value(forHTTPHeaderField: "Content-Type"),
      body: Array(data),
      contentDisposition: httpResponse?.value(forHTTPHeaderField: "Content-Disposition"),
      status: httpResponse?.statusCode ?? 200,
      headers: Self.headers(of: httpResponse)
    )
  }

  /// `URLSession` hands headers over already combined, one value per name, in no order.
  private static func headers(of response: HTTPURLResponse?) -> HeaderList {
    var headers = HeaderList()
    for case (let name as String, let value as String) in response?.allHeaderFields ?? [:] {
      headers.append(name: name, value: value)
    }
    return headers
  }
}

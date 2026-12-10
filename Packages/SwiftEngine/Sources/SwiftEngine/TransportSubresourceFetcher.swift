import DocumentLoader
import Fetch

/// Fetches subresources through an engine's own `HTTPTransport`, for an
/// engine given a transport that is not Fetch's (tests' fixtures). Only
/// the request's URL is used: such a transport sends no referrer and has
/// no modes. A thrown error is a network error.
struct TransportSubresourceFetcher: SubresourceFetching {
  let transport: any HTTPTransport

  func fetch(_ request: Request) async -> Response {
    let fetched: TransportResponse
    do {
      fetched = try await transport.fetch(request.url)
    } catch {
      return .networkError(error as? NetworkError ?? NetworkError(.other, "\(error)"))
    }
    var headers = HeaderList()
    if let contentType = fetched.contentType {
      headers.append(name: "Content-Type", value: contentType)
    }
    var response = Response(
      status: fetched.status, headerList: headers, body: .bytes(fetched.body))
    response.urlList = [fetched.url]
    return response
  }
}

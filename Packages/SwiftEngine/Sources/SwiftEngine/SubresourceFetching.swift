import Fetch

/// What fetches a page's subresources (its stylesheets): Fetch's `Fetcher`
/// in the browser, so they go through the standard's fetch with the
/// engine's cookie store; `TransportSubresourceFetcher` for a page given
/// another transport.
protocol SubresourceFetching: Sendable {
  func fetch(_ request: Request) async -> Response
}

extension Fetcher: SubresourceFetching {}

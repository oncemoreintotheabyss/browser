import Infra
import WebSecurity

extension Fetcher {
  /// Main fetch step 10: an `http` request to a Known HSTS Host goes out as `https`. The
  /// store's checks (a domain, not `localhost`, the match) are in `HSTSStore.upgraded(_:)`. A
  /// store that fails leaves the URL alone: a broken store should not fail a page load.
  ///
  /// https://fetch.spec.whatwg.org/#main-fetch
  func upgradeKnownHSTSHost(_ request: inout Request) async {
    guard let hstsStore, let upgraded = try? await hstsStore.upgraded(request.currentURL) else {
      return
    }
    request.currentURL = upgraded
  }

  /// Processes the response's `Strict-Transport-Security` field lines, in order and
  /// uncombined, since only the first counts (RFC 6797 8.1). A response that arrived is over a
  /// secure transport exactly when its URL is `https`: the network fails a connection with a
  /// certificate error.
  func storeStrictTransportSecurity(of response: Response, for request: Request) async {
    guard let hstsStore else { return }

    let values = response.headerList
      .filter { $0.name.isASCIICaseInsensitiveMatch("Strict-Transport-Security") }
      .map(\.value)
    guard !values.isEmpty else { return }

    let url = request.currentURL
    _ = try? await hstsStore.receive(values, for: url, overSecureTransport: url.scheme == "https")
  }
}

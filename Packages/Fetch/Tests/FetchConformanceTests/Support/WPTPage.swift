import WPTPageFetching
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// What a ported web-platform-tests page does when its script calls `fetch()`: requests from
/// the page's origin with the page as referrer, mode "cors" unless the test says otherwise,
/// through a `FixtureNetwork`.
struct WPTPage {
  /// `http://web-platform.test:8000`, wptserve's main origin.
  static let origin = "http://web-platform.test:8000"

  /// `http://www1.web-platform.test:8000`, its `REMOTE_ORIGIN`.
  static let remoteOrigin = "http://www1.web-platform.test:8000"

  let url: WebURL
  let network: FixtureNetwork

  /// One fetcher for the page, so its fetches share a CORS-preflight cache.
  let fetcher: Fetcher

  /// The page at `path` on `origin`, wptserve's main origin unless given.
  init(_ path: String, origin: String = Self.origin) {
    url = WebURL(origin + path)!
    let network = FixtureNetwork()
    self.network = network
    fetcher = Fetcher(network: network)
  }

  /// The page at `path` on wptserve's main origin for `scheme` (`http`, `https`, or `h2`),
  /// whose fetches go to wptserve itself; `network` is then unused.
  init(_ path: String, server: WPTServer, scheme: String = "http") throws {
    url = try server.url(scheme, path: path)
    network = FixtureNetwork()
    fetcher = Fetcher(network: try server.network(), javaScriptSyntax: JSParserSyntaxCheck())
  }

  /// A request as the `Request` constructor makes one from `input`, relative to the page.
  func request(_ input: String, mode: RequestMode = .cors) -> Request? {
    guard let target = WebURL(input, base: url) else { return nil }
    var request = Request(url: target)
    request.mode = mode
    request.origin = .origin(url.origin)
    request.referrer = .url(url)
    request.isUnsafeRequest = true
    return request
  }

  func fetch(_ request: Request) async -> Response {
    await fetcher.fetch(request)
  }
}

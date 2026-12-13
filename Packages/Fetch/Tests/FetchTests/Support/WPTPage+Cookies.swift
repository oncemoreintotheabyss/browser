import Cookies
import WebURL

@testable import Fetch

extension WPTPage {
  /// The page at `path` on wptserve's main origin, its fetches reading and storing cookies in
  /// `cookieStore`, as a browser's do.
  init(_ path: String, cookieStore: some CookieStore) {
    url = WebURL(Self.origin + path)!
    let network = FixtureNetwork()
    self.network = network
    fetcher = Fetcher(network: network, cookieStore: cookieStore)
  }
}

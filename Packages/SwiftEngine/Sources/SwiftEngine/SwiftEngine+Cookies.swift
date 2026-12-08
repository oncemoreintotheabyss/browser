public import Cookies
import DocumentLoader
import Fetch

extension SwiftEngine {
  /// An engine whose pages send and store cookies through `cookieStore`,
  /// fetching through the Fetch standard's fetch as the default transport does.
  public init(cookieStore: any CookieStore) {
    self.init(transport: FetchTransport(fetcher: Fetcher(cookieStore: cookieStore)))
  }
}

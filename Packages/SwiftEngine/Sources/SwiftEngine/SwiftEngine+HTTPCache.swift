public import Cookies
import DocumentLoader
public import Fetch
public import WebSecurity

extension SwiftEngine {
  /// An engine whose pages send and store cookies through `cookieStore`,
  /// keep Known HSTS Hosts in `hstsStore`, and keep responses in `httpCache`,
  /// which lasts as long as the engine.
  public init(
    cookieStore: any CookieStore,
    hstsStore: any HSTSStore,
    httpCache: any HTTPCachePartition
  ) {
    let fetcher = Fetcher(cookieStore: cookieStore, hstsStore: hstsStore, httpCache: httpCache)
    self.init(transport: FetchTransport(fetcher: fetcher))
  }
}

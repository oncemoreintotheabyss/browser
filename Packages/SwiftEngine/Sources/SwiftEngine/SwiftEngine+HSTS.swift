public import Cookies
import DocumentLoader
import Fetch
public import WebSecurity

extension SwiftEngine {
  /// An engine whose pages send and store cookies through `cookieStore` and
  /// keep Known HSTS Hosts in `hstsStore`, so `http` loads of those hosts go
  /// out as `https`.
  public init(cookieStore: any CookieStore, hstsStore: any HSTSStore) {
    let fetcher = Fetcher(cookieStore: cookieStore, hstsStore: hstsStore)
    self.init(transport: FetchTransport(fetcher: fetcher))
  }
}

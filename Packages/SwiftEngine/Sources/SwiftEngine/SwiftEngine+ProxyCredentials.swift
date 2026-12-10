public import Cookies
import DocumentLoader
public import Fetch
public import WebSecurity

extension SwiftEngine {
  /// An engine with the stores of `init(cookieStore:hstsStore:httpCache:)`
  /// whose pages ask `proxyCredentials` for a user name and password when a
  /// proxy answers 407, and tell it when one works.
  public init(
    cookieStore: any CookieStore,
    hstsStore: any HSTSStore,
    httpCache: any HTTPCachePartition,
    proxyCredentials: any ProxyCredentialProvider
  ) {
    let network = NetworkFrameworkHTTP(proxyCredentials: proxyCredentials)
    let fetcher = Fetcher(
      network: network, cookieStore: cookieStore, hstsStore: hstsStore, httpCache: httpCache)
    self.init(transport: FetchTransport(fetcher: fetcher))
  }
}

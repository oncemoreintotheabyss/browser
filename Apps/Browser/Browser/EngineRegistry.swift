import Cookies
import EngineInterface
import Fetch
import SwiftEngine
import WebKitEngine
import WebSecurity

/// The engines this app was built with. A tab can be rendered by any of them.
///
/// To add an engine, add its package to the project and one line here.
struct EngineRegistry {
  /// The app's cookies, for the engines that fetch through the project's
  /// own Fetch. WebKit keeps its own.
  let cookieStore: any CookieStore

  /// The app's Known HSTS Hosts, for the same engines.
  let hstsStore: any HSTSStore

  /// The app's HTTP cache, for the same engines.
  let httpCache: any HTTPCachePartition

  /// Asked when a proxy wants a user name and password, for the same
  /// engines. WebKit asks through its own delegate.
  let proxyCredentials: any ProxyCredentialProvider

  /// The first engine is the one a new tab uses unless another is chosen.
  var engines: [any Engine] {
    [
      SwiftEngine(
        cookieStore: cookieStore, hstsStore: hstsStore, httpCache: httpCache,
        proxyCredentials: proxyCredentials),
      WebKitEngine(),
    ]
  }
}

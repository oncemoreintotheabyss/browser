import Cookies
import EngineInterface
import SwiftEngine
import WebKitEngine

/// The engines this app was built with. A tab can be rendered by any of them.
///
/// To add an engine, add its package to the project and one line here.
struct EngineRegistry {
  /// The app's cookies, for the engines that fetch through the project's
  /// own Fetch. WebKit keeps its own.
  let cookieStore: any CookieStore

  /// The first engine is the one a new tab uses unless another is chosen.
  var engines: [any Engine] {
    [
      WebKitEngine(),
      SwiftEngine(cookieStore: cookieStore),
    ]
  }
}

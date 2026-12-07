import BrowserData
import Cookies
import Foundation

/// The cookie store keeps session cookies until told the session is over.
/// At launch the app ends the last session, unless it restores it: then the
/// restored tabs keep their session cookies, as they would in other
/// browsers.
struct CookieSessionStart {
  let cookieStore: any CookieStore
  let dataStore: any BrowserDataStore

  /// A home page given at launch, which stops the last session from being
  /// restored.
  let homeURLOverride: URL?

  /// Ends the last session's cookies unless the session is restored, in
  /// the background; a store that fails keeps its cookies.
  ///
  /// - Returns: The store to hand the engines, which waits for that
  ///   decision before every call.
  func run() -> any CookieStore {
    let sessionStart = Task { [cookieStore, dataStore, homeURLOverride] in
      let settings = (try? await dataStore.loadSettings()) ?? BrowserSettings()
      let restoresSession = homeURLOverride == nil && settings.restoresLastSession
      guard !restoresSession else { return }

      try? await cookieStore.endSession()
    }
    return SessionStartingCookieStore(store: cookieStore, sessionStart: sessionStart)
  }
}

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

  /// Ends the last session's cookies unless the session is restored. Runs
  /// in the background; a store that fails keeps its cookies.
  func run() {
    Task { [cookieStore, dataStore, homeURLOverride] in
      let settings = (try? await dataStore.loadSettings()) ?? BrowserSettings()
      let restoresSession = homeURLOverride == nil && settings.restoresLastSession
      guard !restoresSession else { return }

      try? await cookieStore.endSession()
    }
  }
}

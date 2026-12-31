public import ScriptEngineInterface

/// The cookies a test page's `cookieStore` goes to: a page's run asks them for their changes,
/// rather than being told whenever a task gets to it, so that its clock never passes a change
/// that has already been made.
@MainActor
public protocol PageCookieStoreAccess: CookieStoreAccess {
  /// Reports every change made so far, whoever made it, to the handlers given to
  /// `observeChanges(_:)` before it returns.
  func reportChanges()
}

/// A browser engine the app can choose for a tab.
///
/// An engine is a small value that describes itself and makes pages. The app
/// can hold several engines at once and pick one each time it opens a tab.
public protocol Engine: Sendable {
  /// The engine's name as shown to the person choosing it, for example "WebKit".
  var name: String { get }

  /// Makes a new, empty page. Every call returns an independent page with its
  /// own navigation history.
  @MainActor
  func makePage() -> any Page
}

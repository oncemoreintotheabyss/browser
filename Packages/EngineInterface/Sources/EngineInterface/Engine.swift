/// A browser engine the app can choose for a tab.
///
/// An engine is a small value that describes itself and makes pages. The app
/// can hold several engines at once and pick one each time it opens a tab.
public protocol Engine: Sendable {
  /// What tells this engine apart from every other, in reverse-DNS style, for
  /// example "io.github.oncemoreintotheabyss.WebKitEngine".
  ///
  /// It never changes once an engine has shipped, so the app can store it
  /// (with a saved tab, say) and find the same engine again later. It is not
  /// shown to anyone; ``name`` is.
  var identifier: String { get }

  /// The engine's name as shown to the person choosing it, for example "WebKit".
  var name: String { get }

  /// The SF Symbol that stands for the engine where its name is too long, on
  /// a tab for example, or nil when it has none and its name is shown there.
  var symbolName: String? { get }

  /// Makes a new, empty page. Every call returns an independent page with its
  /// own navigation history.
  @MainActor
  func makePage() -> any Page
}

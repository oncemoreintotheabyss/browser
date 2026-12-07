import EngineInterface
import Observation

/// The state of a tab's find bar: whether it shows, the text in it, and
/// what the page last found.
@MainActor
@Observable
final class FindBar {
  private(set) var isShown = false

  /// The text to find, kept when the bar hides so Find Next can search it
  /// again.
  var text = ""

  /// What the page found for ``text``, or `nil` before a search.
  private(set) var result: FindResult?

  /// Whether the field has been asked to take the focus and has not yet.
  private(set) var isFocusRequested = false

  /// "2 of 5", "Not found", or nothing before a search or for empty text.
  var summary: String {
    guard let result, !text.isEmpty else { return "" }
    guard let current = result.currentMatch else { return "Not found" }

    return "\(current + 1) of \(result.matchCount)"
  }

  func show() {
    isShown = true
    isFocusRequested = true
  }

  func hide() {
    isShown = false
    result = nil
  }

  func fieldTookFocus() {
    isFocusRequested = false
  }

  func found(_ result: FindResult) {
    self.result = result
  }
}

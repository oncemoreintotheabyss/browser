import Foundation

extension BrowserTabViewModel {
  /// The suggestions to show beside the address bar, top to bottom: none
  /// unless something has been typed and not submitted.
  var visibleSuggestions: [AddressSuggestion] {
    guard typedAddress != nil else { return [] }

    return suggestions?.shownItems ?? []
  }

  /// The suggestion the arrow keys have highlighted, which Return opens.
  var highlightedSuggestion: AddressSuggestion? {
    guard typedAddress != nil else { return nil }

    return suggestions?.highlighted
  }

  /// Moves the highlight down, for the Down arrow. Returns whether there
  /// were suggestions to move through, so the key press can be left to the
  /// text field when there were not.
  func moveSuggestionHighlightDown() -> Bool {
    guard !visibleSuggestions.isEmpty else { return false }

    suggestions?.moveHighlightDown()
    return true
  }

  /// Moves the highlight up, for the Up arrow.
  func moveSuggestionHighlightUp() -> Bool {
    guard !visibleSuggestions.isEmpty else { return false }

    suggestions?.moveHighlightUp()
    return true
  }

  /// Hides the suggestions, keeping what was typed. Returns whether any were
  /// showing.
  func dismissSuggestions() -> Bool {
    guard !visibleSuggestions.isEmpty else { return false }

    suggestionUpdate?.cancel()
    suggestions?.clear()
    return true
  }

  func open(_ suggestion: AddressSuggestion) {
    load(suggestion.url)
  }

  /// Looks up suggestions for the typed text, replacing a lookup still under
  /// way, or clears them when nothing is typed.
  func suggestForTypedAddress() {
    suggestionUpdate?.cancel()
    guard let suggestions else { return }
    guard let text = typedAddress, !text.trimmingCharacters(in: .whitespaces).isEmpty else {
      suggestions.clear()
      return
    }

    suggestionUpdate = Task {
      await suggestions.update(for: text)
    }
  }
}

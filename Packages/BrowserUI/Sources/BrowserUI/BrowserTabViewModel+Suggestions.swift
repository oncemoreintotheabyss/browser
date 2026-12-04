import Foundation

extension BrowserTabViewModel {
  /// The suggestions to show under the address bar: none unless something
  /// has been typed and not submitted.
  var visibleSuggestions: [AddressSuggestion] {
    guard typedAddress != nil else { return [] }

    return suggestions?.items ?? []
  }

  /// The suggestion the arrow keys have highlighted, which Return opens.
  var highlightedSuggestion: AddressSuggestion? {
    guard typedAddress != nil else { return nil }

    return suggestions?.highlighted
  }

  /// Moves the highlight to the next suggestion. Returns whether there were
  /// suggestions to move through, so the key press can be left to the text
  /// field when there were not.
  func highlightNextSuggestion() -> Bool {
    guard !visibleSuggestions.isEmpty else { return false }

    suggestions?.highlightNext()
    return true
  }

  /// Moves the highlight to the previous suggestion, or off the list.
  func highlightPreviousSuggestion() -> Bool {
    guard !visibleSuggestions.isEmpty else { return false }

    suggestions?.highlightPrevious()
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

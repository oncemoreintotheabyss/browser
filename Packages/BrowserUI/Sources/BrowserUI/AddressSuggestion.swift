import Foundation

/// A page the address bar offers while an address is being typed.
struct AddressSuggestion: Hashable, Identifiable {
  /// Where the suggestion came from, shown beside it.
  enum Source: Hashable {
    case bookmark
    case history
  }

  let url: URL
  let title: String
  let source: Source

  var id: URL {
    url
  }
}

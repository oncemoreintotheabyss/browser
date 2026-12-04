import Foundation

/// Text typed to find pages, in the forms the stores compare against.
///
/// Both stores use this, so they agree on what matches.
struct MatchText {
  /// What a page's address is reduced to before comparing its start with
  /// typed text: lowercased, without the scheme or a leading `www.`.
  static func addressKey(for url: URL) -> String {
    addressKey(of: url.absoluteString)
  }

  private static func addressKey(of address: String) -> String {
    var key = address.lowercased()
    for prefix in ["https://", "http://", "www."] where key.hasPrefix(prefix) {
      key.removeFirst(prefix.count)
    }

    return key
  }

  let text: String

  /// The text trimmed and lowercased, for finding it anywhere.
  var lowercased: String {
    text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
  }

  /// The text reduced the way ``addressKey(for:)`` reduces an address, for
  /// finding addresses that start with it.
  var addressPrefix: String {
    Self.addressKey(of: lowercased)
  }

  var isEmpty: Bool {
    lowercased.isEmpty
  }

  /// Whether `candidate` contains the text, ignoring case.
  func isFound(in candidate: String) -> Bool {
    candidate.lowercased().contains(lowercased)
  }
}

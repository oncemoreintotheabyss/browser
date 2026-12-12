import Foundation

/// An `Accept-Language` value normalized for matching `Vary` (RFC 9111 section 4.1): its
/// language ranges, lowercased, each with its quality, in no order (RFC 9110 section 12.5.4).
///
/// https://www.rfc-editor.org/rfc/rfc9110#section-12.5.4
struct AcceptLanguage: Equatable {
  struct Preference: Hashable {
    var range: String
    /// The qvalue in thousandths, 1000 when absent.
    var quality: Int
  }

  let preferences: Set<Preference>

  /// Nil when an item is not a language range with an optional valid `q` parameter.
  init?(_ value: String) {
    var preferences: Set<Preference> = []
    for item in value.split(separator: ",") {
      let parts = item.split(separator: ";").map { $0.trimmingCharacters(in: .whitespaces) }
      guard let range = parts.first, !range.isEmpty, parts.count <= 2 else { return nil }
      let quality = parts.count == 2 ? Self.quality(parts[1]) : 1000
      guard let quality else { return nil }
      preferences.insert(Preference(range: range.lowercased(), quality: quality))
    }
    self.preferences = preferences
  }

  /// Whether `language`, one language tag, is the only first choice.
  func prefers(_ language: String) -> Bool {
    guard let best = preferences.map(\.quality).max(), best > 0 else { return false }
    let firstChoices = preferences.filter { $0.quality == best }.map(\.range)
    return firstChoices == [language.trimmingCharacters(in: .whitespaces).lowercased()]
  }

  /// `q=` and a qvalue (RFC 9110 section 12.4.2): 0 or 1, with up to three decimals.
  private static func quality(_ parameter: String) -> Int? {
    let lowered = parameter.lowercased()
    guard lowered.hasPrefix("q="), let number = Double(lowered.dropFirst(2)),
      (0...1).contains(number)
    else { return nil }
    return Int((number * 1000).rounded())
  }
}

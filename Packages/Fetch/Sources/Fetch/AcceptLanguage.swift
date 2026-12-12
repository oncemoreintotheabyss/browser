import Foundation

/// The `Accept-Language` value fetch step 13 appends: the user's preferred languages, most
/// preferred first, each later one weighted a tenth less, down to `q=0.1`.
///
/// https://fetch.spec.whatwg.org/#fetching
public enum AcceptLanguage {
  /// The value for the system's preferred languages.
  public static var system: String { value(for: Locale.preferredLanguages) }

  /// The value for `languages`, BCP 47 tags in order of preference; `en` for none.
  public static func value(for languages: [String]) -> String {
    guard let first = languages.first else { return "en" }
    let rest = languages.dropFirst().enumerated().map { index, language in
      let tenths = max(9 - index, 1)
      return "\(language);q=0.\(tenths)"
    }
    return ([first] + rest).joined(separator: ",")
  }
}

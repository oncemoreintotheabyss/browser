import Foundation

/// An implementation's [[AvailableLocales]] for a service, language tags in
/// canonical form without Unicode extensions, and the locale negotiation of
/// ECMA-402 section 9.2 over them.
public struct AvailableLocales: Sendable {
  public let tags: Set<String>
  /// DefaultLocale ( ): the host's locale, one of `tags`.
  public let defaultLocale: String

  public init(_ tags: some Sequence<String>, defaultLocale: String) {
    self.tags = Set(tags)
    self.defaultLocale = defaultLocale
  }

  /// The locales Foundation has data for, canonicalized, with the host's
  /// current locale as the default (or `en` when none of its prefixes is
  /// available).
  public static let system: Self = {
    let tags = Locale.availableIdentifiers.compactMap { identifier in
      LanguageTag(parsing: Locale.identifier(.bcp47, from: identifier))?.canonicalized.identifier
        .description
    }
    let available = Self(tags + ["en"], defaultLocale: "en")
    let current = LanguageTag(parsing: Locale.current.identifier(.bcp47))?.canonicalized
    let defaultLocale = current.flatMap { available.bestAvailableLocale($0.identifier.description) }
    return Self(available.tags, defaultLocale: defaultLocale ?? "en")
  }()

  /// BestAvailableLocale ( availableLocales, locale ): the longest prefix of
  /// `locale` that is available, dropping a singleton with the subtag after
  /// it.
  ///
  /// ECMA-402 section 9.2.2: <https://tc39.es/ecma402/#sec-bestavailablelocale>
  public func bestAvailableLocale(_ locale: String) -> String? {
    var subtags = locale.split(separator: "-").map(String.init)
    while !subtags.isEmpty {
      let candidate = subtags.joined(separator: "-")
      if tags.contains(candidate) { return candidate }
      subtags.removeLast()
      if subtags.count >= 2, subtags[subtags.count - 1].count == 1 {
        subtags.removeLast()
      }
    }
    return nil
  }

  /// LookupSupportedLocales ( availableLocales, requestedLocales ): the
  /// requested tags, as written, whose prefix without Unicode extensions is
  /// available.
  ///
  /// ECMA-402 section 9.2.8: <https://tc39.es/ecma402/#sec-lookupsupportedlocales>
  public func lookupSupportedLocales(_ requestedLocales: [String]) -> [String] {
    requestedLocales.filter { bestAvailableLocale(Self.withoutUnicodeExtension($0).tag) != nil }
  }

  /// LookupMatcher ( availableLocales, requestedLocales ): the first
  /// requested locale with an available prefix, and its Unicode extension;
  /// else the default locale. BestFitMatcher is this too.
  ///
  /// ECMA-402 section 9.2.3: <https://tc39.es/ecma402/#sec-lookupmatcher>
  public func lookupMatcher(_ requestedLocales: [String]) -> LocaleMatch {
    for locale in requestedLocales {
      let (tag, unicodeExtension) = Self.withoutUnicodeExtension(locale)
      if let available = bestAvailableLocale(tag) {
        return LocaleMatch(locale: available, unicodeExtension: unicodeExtension)
      }
    }
    return LocaleMatch(locale: defaultLocale, unicodeExtension: nil)
  }

  /// A tag without its Unicode extension, and that extension.
  static func withoutUnicodeExtension(_ locale: String) -> (tag: String, UnicodeExtension?) {
    guard var parsed = LanguageTag(parsing: locale), let unicodeExtension = parsed.unicodeExtension
    else { return (locale, nil) }
    parsed.unicodeExtension = nil
    return (parsed.description, unicodeExtension)
  }
}

/// What LookupMatcher found: an available locale, and the Unicode extension
/// of the requested tag it came from.
public struct LocaleMatch: Hashable, Sendable {
  public var locale: String
  public var unicodeExtension: UnicodeExtension?
}

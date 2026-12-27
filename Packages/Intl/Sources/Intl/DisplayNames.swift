import Foundation

/// Intl.DisplayNames' names: what a locale calls a language, region,
/// script, currency, or calendar, over Foundation's localized names and
/// CLDR's currency names.
///
/// ECMA-402 section 12: <https://tc39.es/ecma402/#intl-displaynames-objects>
public struct DisplayNames: Sendable {
  /// The data locale, without a Unicode extension.
  public let locale: String
  public let style: DisplayNamesStyle
  public let type: DisplayNamesType
  public let languageDisplay: DisplayNamesLanguageDisplay

  public init(
    locale: String, style: DisplayNamesStyle, type: DisplayNamesType,
    languageDisplay: DisplayNamesLanguageDisplay
  ) {
    self.locale = locale
    self.style = style
    self.type = type
    self.languageDisplay = languageDisplay
  }

  /// The locale's name for a code that CanonicalCodeForDisplayNames gave,
  /// or nil where it has none.
  public func name(of code: String) -> String? {
    let names = Locale(identifier: locale)
    switch type {
    case .calendar:
      return Self.calendarIdentifiers[code].flatMap { names.localizedString(for: $0) }
    case .currency: return currencyName(of: code)
    case .dateTimeField: return nil
    case .language: return names.localizedString(forIdentifier: code)
    case .region: return names.localizedString(forRegionCode: code)
    case .script: return names.localizedString(forScriptCode: code)
    }
  }

  /// A currency's name for the long style, and its symbol or narrow symbol
  /// for the others, where CLDR names the currency.
  private func currencyName(of code: String) -> String? {
    guard let name = CurrencyNameData.names.value(code, "name", locale) else { return nil }
    switch style {
    case .long: return name
    case .narrow: return CurrencyNames.narrowSymbol(of: code, locale: locale)
    case .short: return CurrencyNames.symbol(of: code, locale: locale)
    }
  }

  /// Foundation's calendars by their BCP 47 names.
  static let calendarIdentifiers: [String: Calendar.Identifier] = [
    "buddhist": .buddhist,
    "chinese": .chinese,
    "coptic": .coptic,
    "dangi": .dangi,
    "ethioaa": .ethiopicAmeteAlem,
    "ethiopic": .ethiopicAmeteMihret,
    "gregory": .gregorian,
    "hebrew": .hebrew,
    "indian": .indian,
    "islamic": .islamic,
    "islamic-civil": .islamicCivil,
    "islamic-tbla": .islamicTabular,
    "islamic-umalqura": .islamicUmmAlQura,
    "iso8601": .iso8601,
    "japanese": .japanese,
    "persian": .persian,
    "roc": .republicOfChina,
  ]
}

/// Which kind of code Intl.DisplayNames names: its `type` option, each raw
/// value the option's.
public enum DisplayNamesType: String, Hashable, Sendable, CaseIterable {
  case calendar
  case currency
  case dateTimeField
  case language
  case region
  case script
}

/// How long a name is: Intl.DisplayNames' `style` option.
public enum DisplayNamesStyle: String, Hashable, Sendable, CaseIterable {
  case long
  case narrow
  case short
}

/// Whether a language's name uses its dialect's own name, such as `British
/// English`: Intl.DisplayNames' `languageDisplay` option.
public enum DisplayNamesLanguageDisplay: String, Hashable, Sendable, CaseIterable {
  case dialect
  case standard
}

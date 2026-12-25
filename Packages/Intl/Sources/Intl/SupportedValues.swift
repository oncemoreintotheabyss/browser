/// The values this implementation supports for each key of
/// Intl.supportedValuesOf, but time zones, which are the JavaScript
/// engine's: each list sorted, without duplicates.
///
/// ECMA-402 section 8.3.2: <https://tc39.es/ecma402/#sec-intl.supportedvaluesof>
public enum SupportedValues {
  /// The calendars of the Intl era and monthCode proposal: CLDR's BCP 47
  /// calendars without `islamic` and `islamic-rgsa`, which depend on
  /// sightings, and the deprecated `islamicc`.
  ///
  /// Intl era and monthCode: <https://tc39.es/proposal-intl-era-monthcode/>
  public static let calendars = [
    "buddhist", "chinese", "coptic", "dangi", "ethioaa", "ethiopic", "gregory", "hebrew", "indian",
    "islamic-civil", "islamic-tbla", "islamic-umalqura", "iso8601", "japanese", "persian", "roc",
  ]

  /// The root collations, as `LocaleInfo.collations(of:)` gives for every
  /// locale.
  public static let collations = ["emoji", "eor"]

  /// The ISO 4217 codes in CLDR's BCP 47 data, in uppercase.
  public static let currencies: [String] = LocaleDataResource.records(named: "currencies")
    .compactMap(\.first).sorted()

  /// The numbering systems with a digit for each of 0 to 9.
  public static var numberingSystems: [String] { NumberingSystems.digits.keys.sorted() }

  /// ECMA-402's sanctioned single units, Table 2.
  ///
  /// ECMA-402 section 6.6.2: <https://tc39.es/ecma402/#table-sanctioned-single-unit-identifiers>
  public static let units = [
    "acre", "bit", "byte", "celsius", "centimeter", "day", "degree", "fahrenheit", "fluid-ounce",
    "foot", "gallon", "gigabit", "gigabyte", "gram", "hectare", "hour", "inch", "kilobit",
    "kilobyte", "kilogram", "kilometer", "liter", "megabit", "megabyte", "meter", "microsecond",
    "mile", "mile-scandinavian", "milliliter", "millimeter", "millisecond", "minute", "month",
    "nanosecond", "ounce", "percent", "petabyte", "pound", "second", "stone", "terabit", "terabyte",
    "week", "yard", "year",
  ]
}

/// CLDR's numbering systems that write a digit for each of 0 to 9.
public enum NumberingSystems {
  /// Each numbering system's digits, for 0 to 9 in order.
  static let digits: [String: [Character]] = {
    var digits: [String: [Character]] = [:]
    for record in LocaleDataResource.records(named: "numbering-system-digits")
    where record.count == 2 {
      let characters = Array(record[1])
      if characters.count == 10 { digits[record[0]] = characters }
    }
    return digits
  }()

  /// The digits of a numbering system, for 0 to 9, or nil for one that
  /// does not write a digit for each.
  public static func digits(of name: String) -> [Character]? {
    digits[name]
  }
}

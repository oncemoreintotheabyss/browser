import Intl
import JSHeap

/// The options of Intl.Locale's constructor, which replace parts of the tag.
/// Each subtag is checked against UTS 35's grammar by the Intl package's
/// parser, reading it in a tag made around it.
extension JSRuntime {
  /// UpdateLanguageId ( tag, options ): the language, script, region, and
  /// variants the options give, in that order, each checked as it is read.
  ///
  /// ECMA-402 section 14.1.2: <https://tc39.es/ecma402/#sec-updatelanguageid>
  mutating func updatedLanguageIdentifier(_ identifier: LanguageIdentifier, _ options: JSObject)
    throws(JSThrow) -> LanguageIdentifier
  {
    var updated = identifier
    if let language = try stringOption(options, "language") {
      guard let subtag = Self.languageSubtag(language) else {
        throw makeError(.rangeError, "\(language) is not a valid language subtag")
      }
      updated.language = subtag
    }
    if let script = try stringOption(options, "script") {
      guard let parts = Self.identifierParts(script), let subtag = parts.script,
        parts == LanguageIdentifier(language: "und", script: subtag)
      else { throw makeError(.rangeError, "\(script) is not a valid script subtag") }
      updated.script = subtag
    }
    if let region = try stringOption(options, "region") {
      guard let parts = Self.identifierParts(region), let subtag = parts.region,
        parts == LanguageIdentifier(language: "und", region: subtag)
      else { throw makeError(.rangeError, "\(region) is not a valid region subtag") }
      updated.region = subtag
    }
    if let variants = try stringOption(options, "variants") {
      guard let parts = Self.identifierParts(variants), !parts.variants.isEmpty,
        parts == LanguageIdentifier(language: "und", variants: parts.variants)
      else { throw makeError(.rangeError, "\(variants) are not valid variant subtags") }
      updated.variants = parts.variants
    }
    return updated
  }

  /// The Unicode extension with the keywords the options give replacing or
  /// joining its own: steps 15 to 34 of the constructor, then
  /// MakeLocaleRecord's replacements.
  ///
  /// ECMA-402 section 14.1.3: <https://tc39.es/ecma402/#sec-makelocalerecord>
  mutating func updatedUnicodeExtension(_ unicodeExtension: UnicodeExtension?, _ options: JSObject)
    throws(JSThrow) -> UnicodeExtension?
  {
    let replacements = try localeKeywordOptions(options)
    guard !replacements.isEmpty else { return unicodeExtension }
    var updated = unicodeExtension ?? UnicodeExtension()
    for keyword in replacements {
      if let index = updated.keywords.firstIndex(where: { $0.key == keyword.key }) {
        updated.keywords[index].value = keyword.value
      } else {
        updated.keywords.append(keyword)
      }
    }
    return updated
  }

  /// The keyword options, read in the constructor's order: `calendar`,
  /// `collation`, `firstDayOfWeek`, `hourCycle`, `caseFirst`, `numeric`,
  /// and `numberingSystem`.
  mutating func localeKeywordOptions(_ options: JSObject) throws(JSThrow) -> [UnicodeKeyword] {
    var keywords: [UnicodeKeyword] = []
    if let calendar = try typeOption(options, "calendar", key: "ca") {
      keywords.append(calendar)
    }
    if let collation = try typeOption(options, "collation", key: "co") {
      keywords.append(collation)
    }
    if let weekday = try typeOption(options, "firstDayOfWeek", key: "fw") {
      keywords.append(weekday)
    }
    let hourCycles = ["h11", "h12", "h23", "h24"]
    if let hourCycle = try stringOption(options, "hourCycle", allowed: hourCycles) {
      keywords.append(UnicodeKeyword(key: "hc", value: [hourCycle]))
    }
    if let caseFirst = try stringOption(options, "caseFirst", allowed: ["upper", "lower", "false"])
    {
      keywords.append(UnicodeKeyword(key: "kf", value: [caseFirst]))
    }
    let numeric = try get(options, heap.propertyKey("numeric"), receiver: .object(options))
    if !numeric.isUndefined {
      keywords.append(UnicodeKeyword(key: "kn", value: [toBoolean(numeric) ? "true" : "false"]))
    }
    if let numberingSystem = try typeOption(options, "numberingSystem", key: "nu") {
      keywords.append(numberingSystem)
    }
    return keywords
  }

  /// A string option whose value must match UTS 35's `type`: subtags of
  /// three to eight letters and digits. `firstDayOfWeek` takes a weekday's
  /// number too (WeekdayToString).
  mutating func typeOption(_ options: JSObject, _ name: String, key: String)
    throws(JSThrow) -> UnicodeKeyword?
  {
    guard var value = try stringOption(options, name) else { return nil }
    if key == "fw" {
      value = Self.weekdayName(value)
    }
    guard let tag = LanguageTag(parsing: "und-u-\(key)-\(value)"),
      let keyword = tag.unicodeExtension?.keywords.first, !keyword.value.isEmpty,
      tag
        == LanguageTag(
          identifier: LanguageIdentifier(language: "und"),
          unicodeExtension: UnicodeExtension(keywords: [keyword]))
    else { throw makeError(.rangeError, "\(value) is not a valid value for \(name)") }
    return keyword
  }

  /// WeekdayToString ( fw ): a weekday's number from 0 to 7 as its name.
  ///
  /// ECMA-402: <https://tc39.es/proposal-intl-locale-info/#sec-weekdaytostring>
  static func weekdayName(_ value: String) -> String {
    let names = [
      "0": "sun", "1": "mon", "2": "tue", "3": "wed", "4": "thu", "5": "fri", "6": "sat",
      "7": "sun",
    ]
    return names[value] ?? value
  }

  /// `value` in lowercase if it is a `unicode_language_subtag`.
  static func languageSubtag(_ value: String) -> String? {
    let subtag = value.lowercased()
    guard
      LanguageTag(parsing: value) == LanguageTag(identifier: LanguageIdentifier(language: subtag))
    else { return nil }
    return subtag
  }

  /// The language identifier `und-<value>` reads as, if that is all it is.
  static func identifierParts(_ value: String) -> LanguageIdentifier? {
    guard let tag = LanguageTag(parsing: "und-\(value)"),
      tag == LanguageTag(identifier: tag.identifier)
    else { return nil }
    return tag.identifier
  }
}

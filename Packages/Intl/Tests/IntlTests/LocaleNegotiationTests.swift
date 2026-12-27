import Intl
import Testing

@Suite struct LocaleNegotiationTests {
  let available = AvailableLocales(
    ["de", "de-AT", "en", "en-GB", "zh-Hant-TW"], defaultLocale: "en")

  @Test(arguments: [
    ("de-AT", "de-AT"),
    ("de-CH", "de"),
    ("zh-Hant-TW-x-private", "zh-Hant-TW"),
    ("en-GB-oxendict", "en-GB"),
    ("de-a-foo-bar", "de"),
    ("fr", nil),
  ])
  func bestAvailableLocale(locale: String, expected: String?) {
    #expect(available.bestAvailableLocale(locale) == expected)
  }

  @Test func lookupSupportedLocalesKeepsTheRequestedTags() {
    let supported = available.lookupSupportedLocales(["fr", "de-CH-u-co-phonebk", "en"])
    #expect(supported == ["de-CH-u-co-phonebk", "en"])
  }

  @Test func lookupMatcherTakesTheFirstMatchAndItsExtension() {
    let match = available.lookupMatcher(["fr", "de-CH-u-co-phonebk", "en"])
    #expect(match.locale == "de")
    #expect(
      match.unicodeExtension
        == UnicodeExtension(keywords: [UnicodeKeyword(key: "co", value: ["phonebk"])]))
  }

  @Test func lookupMatcherFallsBackToTheDefaultLocale() {
    let match = available.lookupMatcher(["fr"])
    #expect(match.locale == "en")
    #expect(match.unicodeExtension == nil)
  }

  static func collationData(locale: String, key: String) -> [String] {
    switch key {
    case "co": locale == "de" ? ["default", "phonebk"] : ["default"]
    case "kn": ["false", "true"]
    default: []
    }
  }

  @Test(arguments: [
    (["de-u-co-phonebk"], [:], "de-u-co-phonebk", ["co": "phonebk", "kn": "false"]),
    (["de-u-co-pinyin"], [:], "de", ["co": "default", "kn": "false"]),
    (["de-u-kn"], [:], "de-u-kn", ["co": "default", "kn": "true"]),
    (["de-u-kn-true"], ["kn": "false"], "de", ["co": "default", "kn": "false"]),
    (["de-u-co-phonebk"], ["co": "phonebk"], "de-u-co-phonebk", ["co": "phonebk", "kn": "false"]),
    (["de"], ["co": "PHONEBK"], "de", ["co": "phonebk", "kn": "false"]),
    (["en-GB-u-co-phonebk"], [:], "en-GB", ["co": "default", "kn": "false"]),
  ])
  func resolveLocale(
    requested: [String], options: [String: String], locale: String, values: [String: String]
  ) {
    let resolved = available.resolveLocale(
      requested, options: options, relevantExtensionKeys: ["co", "kn"],
      localeData: Self.collationData)
    #expect(resolved.locale == locale)
    #expect(resolved.values == values)
  }

  @Test func resolveLocaleKeepsTheDataLocaleWithoutTheExtension() {
    let resolved = available.resolveLocale(
      ["de-u-co-phonebk"], options: [:], relevantExtensionKeys: ["co"],
      localeData: Self.collationData)
    #expect(resolved.dataLocale == "de")
  }

  @Test(arguments: [
    (["de"], nil),
    (["de-u-co-phonebk"], "phonebk"),
    (["de-u-co-pinyin"], nil),
  ])
  func resolveLocaleWithANullDefault(requested: [String], collation: String?) {
    let resolved = available.resolveLocale(
      requested, options: [:], relevantExtensionKeys: ["co"]
    ) { _, _ in [nil, "phonebk"] }
    #expect(resolved.values["co"] == collation)
  }

  @Test func aNullOptionReplacesTheExtensionsValue() {
    let resolved = available.resolveLocale(
      ["de-u-co-phonebk"], options: ["co": String?.none], relevantExtensionKeys: ["co"]
    ) { _, _ in [nil, "phonebk"] }
    #expect(resolved.values["co"] == nil)
    #expect(resolved.locale == "de")
  }

  @Test func theSystemsLocalesAreCanonicalAndIncludeTheDefault() {
    let system = AvailableLocales.system
    #expect(system.tags.contains("en"))
    #expect(system.tags.contains(system.defaultLocale))
    #expect(!system.tags.contains("iw"))
    #expect(system.tags.allSatisfy { LanguageTag(parsing: $0)?.canonicalized.description == $0 })
  }
}

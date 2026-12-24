import Intl
import Testing

@Suite struct LanguageTagAliasTests {
  @Test(arguments: [
    ("cmn", "zh"),
    ("CMN-hANS", "zh-Hans"),
    ("cmn-hans-cn", "zh-Hans-CN"),
    ("cmn-hans-cn-u-ca-t-ca-x-t-u", "zh-Hans-CN-t-ca-u-ca-x-t-u"),
    ("sgn-GR", "gss"),
    ("ji", "yi"),
    ("de-DD", "de-DE"),
    ("in", "id"),
    ("art-lojban", "jbo"),
    ("zh-guoyu", "zh"),
    ("zh-hakka", "hak"),
    ("und-aaland", "und-AX"),
    ("de-aaland", "de-AX"),
    ("und-Qaai", "und-Zinh"),
    ("el-polytoni", "el-polyton"),
    ("ja-latn-hepburn-heploc", "ja-Latn-alalc97"),
    ("sh", "sr-Latn"),
    ("sh-Cyrl", "sr-Cyrl"),
    ("cnr", "sr-ME"),
    ("cnr-BA", "sr-BA"),
    ("es-419", "es-419"),
    ("de-gregory-u-ca-gregory", "de-gregory-u-ca-gregory"),
  ])
  func replacesTheLanguageIdentifiersAliases(tag: String, canonical: String) throws {
    let parsed = try #require(LanguageTag(parsing: tag))
    #expect(parsed.canonicalized.description == canonical)
  }

  @Test(arguments: [
    ("ru-SU", "ru-RU"),
    ("en-810", "en-RU"),
    ("und-SU", "und-RU"),
    ("und-Latn-SU", "und-Latn-RU"),
    ("hy-SU", "hy-AM"),
    ("und-Armn-810", "und-Armn-AM"),
    ("sr-CS", "sr-RS"),
    ("sr-Latn-CS", "sr-Latn-RS"),
    ("en-004", "en-AF"),
  ])
  func picksTheLikelyRegionOfASplitRegion(tag: String, canonical: String) throws {
    let parsed = try #require(LanguageTag(parsing: tag))
    #expect(parsed.canonicalized.description == canonical)
  }

  @Test(arguments: [
    ("und-u-ca-ethiopic-amete-alem", "und-u-ca-ethioaa"),
    ("und-u-ca-islamicc", "und-u-ca-islamic-civil"),
    ("und-u-ca-islamic-civil", "und-u-ca-islamic-civil"),
    ("und-u-ks-primary", "und-u-ks-level1"),
    ("und-u-ms-imperial", "und-u-ms-uksystem"),
    ("und-u-tz-cnckg", "und-u-tz-cnsha"),
    ("und-u-tz-eire", "und-u-tz-iedub"),
    ("und-u-tz-zulu", "und-u-tz-utc"),
    ("und-u-kb-yes", "und-u-kb"),
    ("und-u-kf-yes", "und-u-kf-yes"),
    ("und-u-rg-no23", "und-u-rg-no50"),
    ("und-u-rg-lud", "und-u-rg-lucl"),
    ("und-NO-u-sd-no23", "und-NO-u-sd-no50"),
    ("en-t-iw", "en-t-he"),
    ("sl-t-sl-rozaj-biske-1994", "sl-t-sl-1994-biske-rozaj"),
    ("und-Latn-t-und-hani-m0-names", "und-Latn-t-und-hani-m0-prprname"),
    ("en-t-m0-true", "en-t-m0-true"),
  ])
  func replacesTheExtensionsAliases(tag: String, canonical: String) throws {
    let parsed = try #require(LanguageTag(parsing: tag))
    #expect(parsed.canonicalized.description == canonical)
  }
}

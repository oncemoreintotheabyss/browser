import Intl
import Testing

@Suite struct LikelySubtagsTests {
  @Test(arguments: [
    ("en", "en-Latn-US"),
    ("en-Latn", "en-Latn-US"),
    ("en-Shaw", "en-Shaw-GB"),
    ("en-Arab", "en-Arab-US"),
    ("en-GB", "en-Latn-GB"),
    ("en-FR", "en-Latn-FR"),
    ("it-Kana-CA", "it-Kana-CA"),
    ("und", "en-Latn-US"),
    ("und-Thai", "th-Thai-TH"),
    ("und-419", "es-Latn-419"),
    ("und-150", "en-Latn-150"),
    ("und-AT", "de-Latn-AT"),
    ("und-Cyrl-RO", "bg-Cyrl-RO"),
    ("und-AQ", "en-Latn-AQ"),
    ("en-fonipa", "en-Latn-US-fonipa"),
  ])
  func addsLikelySubtags(identifier: String, maximal: String) throws {
    let parsed = try #require(LanguageTag(parsing: identifier))
    #expect(parsed.identifier.addingLikelySubtags.description == maximal)
  }

  @Test(arguments: [
    ("en", "en"),
    ("en-Latn", "en"),
    ("ar-Arab", "ar"),
    ("en-US", "en"),
    ("en-GB", "en-GB"),
    ("en-Shaw-GB", "en-Shaw"),
    ("en-Arab-US", "en-Arab"),
    ("en-Latn-FR", "en-FR"),
    ("it-Kana-CA", "it-Kana-CA"),
    ("th-Thai-TH", "th"),
    ("es-Latn-419", "es-419"),
    ("bg-Cyrl-RO", "bg-RO"),
    ("und-Latn-AQ", "en-AQ"),
    ("en-Latn-US-fonipa", "en-fonipa"),
  ])
  func removesLikelySubtags(identifier: String, minimal: String) throws {
    let parsed = try #require(LanguageTag(parsing: identifier))
    #expect(parsed.identifier.removingLikelySubtags.description == minimal)
  }
}

import Intl
import Testing

@Suite struct LanguageTagCanonicalSyntaxTests {
  @Test(arguments: [
    ("de", "de"),
    ("DE-de", "de-DE"),
    ("CMN-hANS", "cmn-Hans"),
    ("es-419", "es-419"),
    ("sl-rozaj-biske-1994", "sl-1994-biske-rozaj"),
    ("it-u-nu-latn-ca-gregory", "it-u-ca-gregory-nu-latn"),
    ("en-u-ca-gregory-ca-buddhist", "en-u-ca-gregory"),
    ("en-u-zz-yy-aa", "en-u-aa-yy-zz"),
    ("en-u-ca-true", "en-u-ca"),
    ("en-u-kn-true-ca-true-foo", "en-u-ca-true-foo-kn"),
    ("da-u-bbb-aaa-bbb-co-search", "da-u-aaa-bbb-co-search"),
    ("DE-T-M0-DIN-K0-QWERTZ", "de-t-k0-qwertz-m0-din"),
    ("en-t-m0-true", "en-t-m0-true"),
    ("sl-t-sl-rozaj-biske-1994", "sl-t-sl-1994-biske-rozaj"),
    ("und-Latn-t-und-hani-m0-names", "und-Latn-t-und-hani-m0-names"),
    ("cmn-hans-cn-u-ca-t-ca-x-t-u", "cmn-Hans-CN-t-ca-u-ca-x-t-u"),
    ("en-b-ccc-a-bbb", "en-a-bbb-b-ccc"),
    ("en-x-u-foo", "en-x-u-foo"),
    ("en-a-bar-u-baz-x-u-foo", "en-a-bar-u-baz-x-u-foo"),
    ("EN-X-PRIVATE", "en-x-private"),
  ])
  func writesTheCanonicalSyntax(tag: String, canonical: String) throws {
    let parsed = try #require(LanguageTag(parsing: tag))
    #expect(parsed.canonicalSyntax.description == canonical)
  }

  @Test func keepsTheOrderItWasWrittenInUntilCanonicalized() throws {
    let parsed = try #require(LanguageTag(parsing: "en-u-nu-latn-ca-gregory"))
    #expect(parsed.description == "en-u-nu-latn-ca-gregory")
  }
}

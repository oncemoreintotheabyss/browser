import Intl
import Testing

@Suite struct LanguageTagParsingTests {
  @Test(arguments: [
    "de",
    "DE-de",
    "cmn-hans-cn",
    "es-419",
    "sl-rozaj-biske-1994",
    "de-1996",
    "abcde",
    "en-u-ca-gregory",
    "en-u-attr",
    "en-u-attr-co-search",
    "en-u-0c",
    "en-u-kn",
    "en-u-attr-ab-ca",
    "en-u-ca-gregory-ca",
    "en-t-iw",
    "en-t-m0-true",
    "de-t-m0-din-k0-qwertz",
    "en-a-bar",
    "en-a-bar-x-u-foo",
    "en-x-u-foo-a-bar",
    "cmn-hans-cn-u-ca-t-ca-x-t-u",
    "en-x-1",
  ])
  func parsesAStructurallyValidTag(tag: String) {
    #expect(LanguageTag(parsing: tag) != nil)
  }

  @Test(arguments: [
    "",
    "en-",
    "-en",
    "en--us",
    "en_US",
    "root",
    "abcd",
    "abcdefghi",
    "x-private",
    "i-klingon",
    "en-latn-latn",
    "en-us-us",
    "zh-cmn-Hans",
    "de-1996-1996",
    "de-DE-1996-1996",
    "en-u",
    "en-u-c0",
    "en-u-00",
    "en-u-ca-abcdefghi",
    "en-a",
    "en-a-x",
    "en-a-b-c",
    "en-u-ca-u-nu",
    "en-x",
    "en-x-123456789",
    "en-t",
    "en-t-root",
    "en-t-ar-aao",
    "en-t-en-latn-latn",
    "en-t-en-latn-gb-ab",
    "en-t-d0",
    "en-t-d0-m0",
    "en-t-d0-x-private",
    "en-t-en-1994-1994",
    "ēn",
  ])
  func rejectsATagThatIsNotStructurallyValid(tag: String) {
    #expect(LanguageTag(parsing: tag) == nil)
  }

  @Test func readsEachPart() throws {
    let tag = try #require(
      LanguageTag(parsing: "SL-latn-IT-rozaj-u-attr-ca-buddhist-t-en-m0-din-a-bar-x-private"))
    #expect(tag.identifier.language == "sl")
    #expect(tag.identifier.script == "latn")
    #expect(tag.identifier.region == "it")
    #expect(tag.identifier.variants == ["rozaj"])
    #expect(tag.unicodeExtension?.attributes == ["attr"])
    #expect(tag.unicodeExtension?.keywords == [UnicodeKeyword(key: "ca", value: ["buddhist"])])
    #expect(tag.transformedExtension?.language?.language == "en")
    #expect(tag.transformedExtension?.fields == [TransformedField(key: "m0", value: ["din"])])
    #expect(tag.otherExtensions == [OtherExtension(singleton: "a", subtags: ["bar"])])
    #expect(tag.privateUse == ["private"])
  }
}

import Testing
import TextEncoding

@testable import DocumentLoader

/// "The algorithm for extracting a character encoding from a meta element", given the value of
/// a `content` attribute.
@Suite struct MetaContentCharsetTests {
  static func extract(_ content: String) -> Encoding? {
    MetaContentCharset.encoding(in: content)
  }

  @Test func findsAnUnquotedCharset() {
    #expect(Self.extract("text/html; charset=iso-8859-2") == .iso8859Part2)
  }

  @Test func matchesTheWordCaseInsensitivelyAndSkipsWhitespace() {
    #expect(Self.extract("text/html;CharSet \t= \nkoi8-r") == .koi8R)
  }

  @Test func endsAnUnquotedValueAtWhitespaceOrSemicolon() {
    #expect(Self.extract("charset=utf-8;x=y") == .utf8)
    #expect(Self.extract("charset=utf-8 x") == .utf8)
  }

  @Test func readsAQuotedValue() {
    #expect(Self.extract("charset='utf-8'") == .utf8)
    #expect(Self.extract("charset=\"windows-1251\" trailing") == .windows1251)
  }

  @Test func returnsNothingForAnUnmatchedQuote() {
    #expect(Self.extract("charset='utf-8") == nil)
    #expect(Self.extract("charset=\"utf-8") == nil)
  }

  @Test func returnsNothingWhenNothingFollowsTheEqualsSign() {
    #expect(Self.extract("charset=") == nil)
    #expect(Self.extract("charset= ") == nil)
  }

  @Test func keepsLookingAfterACharsetWithoutAnEqualsSign() {
    #expect(Self.extract("charset; charset=utf-8") == .utf8)
    #expect(Self.extract("charsetcharset=gbk") == .gbk)
  }

  @Test func returnsNothingWithoutTheWord() {
    #expect(Self.extract("text/html") == nil)
  }

  @Test func returnsNothingForALabelThatIsNotAnEncoding() {
    #expect(Self.extract("charset=bogus") == nil)
  }

  @Test func doesNotUnescapeOrRequireMatchingQuotesLikeHTTP() {
    #expect(Self.extract("charset='utf-8\"") == nil)
    #expect(Self.extract("charset=\"utf\\-8\"") == nil)
  }
}

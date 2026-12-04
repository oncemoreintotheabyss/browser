import Foundation
import Testing

@testable import Cookies

/// RFC 6265bis (draft-ietf-httpbis-rfc6265bis-22) section 5.1.1.
struct CookieDateTests {
  private func date(_ text: String) -> Date? {
    CookieDate(parsing: Array(text.utf8))?.date
  }

  private func utc(_ text: String) throws -> Date {
    try Date(text, strategy: .iso8601)
  }

  @Test func parsesTheIMFFixdateForm() throws {
    #expect(date("Wed, 09 Jun 2021 10:18:14 GMT") == (try utc("2021-06-09T10:18:14Z")))
  }

  @Test func parsesTheFormWithDashes() throws {
    #expect(date("Sun, 18-Apr-2027 21:06:29 GMT") == (try utc("2027-04-18T21:06:29Z")))
  }

  @Test func readsTokensInAnyOrder() throws {
    #expect(date("Mon Dec 10 16:32:30 2007 GMT") == (try utc("2007-12-10T16:32:30Z")))
  }

  @Test func matchesMonthNamesByTheirFirstThreeLettersInAnyCase() throws {
    #expect(date("10 DECEMBER 2007 16:32:30") == (try utc("2007-12-10T16:32:30Z")))
  }

  @Test func addsCenturiesToTwoDigitYears() throws {
    #expect(date("01-Jan-70 00:00:00") == (try utc("1970-01-01T00:00:00Z")))
    #expect(date("01-Jan-69 00:00:00") == (try utc("2069-01-01T00:00:00Z")))
  }

  @Test func allowsTrailingTextAfterNumbers() throws {
    #expect(date("10th Dec 2007z 16:32:30gmt") == (try utc("2007-12-10T16:32:30Z")))
  }

  @Test func rejectsAMissingPart() {
    #expect(date("Mon, 10 Dec 2007") == nil)
    #expect(date("10 2007 16:32:30") == nil)
  }

  @Test func rejectsOutOfRangeFields() {
    #expect(date("32 Dec 2007 16:32:30") == nil)
    #expect(date("10 Dec 1600 16:32:30") == nil)
    #expect(date("10 Dec 2007 24:00:00") == nil)
    #expect(date("10 Dec 2007 23:60:00") == nil)
    #expect(date("10 Dec 2007 23:59:60") == nil)
  }

  @Test func rejectsADayTheMonthDoesNotHave() throws {
    #expect(date("30 Feb 2008 00:00:00") == nil)
    #expect(date("29 Feb 2008 00:00:00") == (try utc("2008-02-29T00:00:00Z")))
    #expect(date("29 Feb 2100 00:00:00") == nil)
  }

  @Test func rejectsThreeDigitDays() {
    #expect(date("100 Dec 2007 16:32:30") == nil)
  }

  @Test func takesTheFirstTokenOfEachKind() throws {
    let expected = try utc("2007-12-10T16:32:30Z")
    #expect(date("10 Dec 2007 16:32:30 11 Jan 2008 17:00:00") == expected)
  }
}

import Foundation
import Testing

@testable import ReaderMode

@Suite struct PublishedDateTests {
  @Test(arguments: [
    ("2026-03-04", "March 4, 2026"),
    ("2026-03-04T10:15:00", "March 4, 2026"),
    ("2026-03-04T10:15:00Z", "March 4, 2026"),
    ("2026-03-04T10:15:00.250Z", "March 4, 2026"),
    ("2026-03-04T10:15:00+01:00", "March 4, 2026"),
    ("2026-03-04T10:15:00+0100", "March 4, 2026"),
    ("4 March, morning edition", "4 March, morning edition"),
  ])
  func theDayIsReadFromTheFormsPagesUse(stated: String, text: String) {
    #expect(self.text(stated, timeZone: .gmt) == text)
  }

  @Test func aMomentIsOnTheReadersDayAndABareDayIsNotMoved() throws {
    let tokyo = try #require(TimeZone(identifier: "Asia/Tokyo"))
    let losAngeles = try #require(TimeZone(identifier: "America/Los_Angeles"))
    #expect(text("2026-03-04T23:30:00Z", timeZone: tokyo) == "March 5, 2026")
    #expect(text("2026-03-04T23:30:00.250Z", timeZone: tokyo) == "March 5, 2026")
    #expect(text("2026-03-04T23:30:00+0000", timeZone: tokyo) == "March 5, 2026")
    #expect(text("2026-03-04", timeZone: losAngeles) == "March 4, 2026")
  }

  private func text(_ stated: String, timeZone: TimeZone) -> String {
    PublishedDate(stated).text(locale: Locale(identifier: "en_US"), timeZone: timeZone)
  }
}

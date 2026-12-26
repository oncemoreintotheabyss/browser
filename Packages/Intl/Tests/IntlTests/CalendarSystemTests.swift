import Foundation
import Intl
import Testing

@Suite struct CalendarSystemTests {
  static func calendar(_ identifier: String) throws -> CalendarSystem {
    try #require(CalendarSystem(identifier))
  }

  /// Days since 1970-01-01 of a Gregorian date.
  static func epochDays(_ year: Int, _ month: Int, _ day: Int) -> Int {
    var gregorian = Calendar(identifier: .gregorian)
    gregorian.timeZone = .gmt
    let components = DateComponents(year: year, month: month, day: day)
    let date = gregorian.date(from: components) ?? .distantPast
    return Int(date.timeIntervalSince1970 / 86_400)
  }

  @Test func theISOCalendarAndUnknownNamesAreNotCalendarSystems() {
    #expect(CalendarSystem("iso8601") == nil)
    #expect(CalendarSystem("julian") == nil)
  }

  @Test func aHebrewCommonYearHasAdarAsItsSixthMonth() throws {
    let date = try Self.calendar("hebrew").date(epochDays: Self.epochDays(2025, 3, 1))
    #expect(date.year == 5785)
    #expect(date.month == 6)
    #expect(date.monthCode == MonthCode(number: 6, isLeap: false))
    #expect(date.day == 1)
    #expect(date.monthsInYear == 12)
    #expect(!date.inLeapYear)
    #expect(date.era == "am")
    #expect(date.eraYear == 5785)
  }

  @Test func aHebrewLeapYearHasAdarIBeforeAdar() throws {
    let date = try Self.calendar("hebrew").date(epochDays: Self.epochDays(2024, 3, 1))
    #expect(date.year == 5784)
    #expect(date.month == 6)
    #expect(date.monthCode.description == "M05L")
    #expect(date.day == 21)
    #expect(date.monthsInYear == 13)
    #expect(date.daysInYear == 383)
    #expect(date.inLeapYear)
  }

  @Test func aChineseYearIsTheISOYearItStartsIn() throws {
    let date = try Self.calendar("chinese").date(epochDays: Self.epochDays(2025, 8, 1))
    #expect(date.year == 2025)
    #expect(date.monthCode.description == "M06L")
    #expect(date.month == 7)
    #expect(date.day == 8)
    #expect(date.era == nil)
    #expect(date.eraYear == nil)
    let beforeNewYear = try Self.calendar("chinese").date(epochDays: Self.epochDays(2025, 1, 1))
    #expect(beforeNewYear.year == 2024)
    #expect(beforeNewYear.monthCode.description == "M12")
  }

  @Test func japaneseErasStartMidYearFromMeijiSixOn() throws {
    let calendar = try Self.calendar("japanese")
    let reiwa = calendar.date(epochDays: Self.epochDays(2019, 5, 1))
    #expect(reiwa.era == "reiwa" && reiwa.eraYear == 1 && reiwa.year == 2019)
    let heisei = calendar.date(epochDays: Self.epochDays(2019, 4, 30))
    #expect(heisei.era == "heisei" && heisei.eraYear == 31)
    let meiji = calendar.date(epochDays: Self.epochDays(1873, 1, 1))
    #expect(meiji.era == "meiji" && meiji.eraYear == 6)
    let common = calendar.date(epochDays: Self.epochDays(1872, 12, 31))
    #expect(common.era == "ce" && common.eraYear == 1872)
    #expect(calendar.arithmeticYear(era: "meiji", eraYear: 6) == 1873)
    #expect(calendar.arithmeticYear(era: "bc", eraYear: 1) == 0)
    #expect(calendar.hasMidYearEras)
  }

  @Test func erasCountFromTheArithmeticYear() throws {
    let ethiopic = try Self.calendar("ethiopic")
    let date = ethiopic.date(epochDays: 0)
    #expect(date.era == "am" && date.eraYear == 1962 && date.year == 1962)
    #expect(ethiopic.arithmeticYear(era: "aa", eraYear: 5500) == 0)
    #expect(try Self.calendar("gregory").canonicalEra("ad") == "ce")
    #expect(try Self.calendar("roc").date(epochDays: Self.epochDays(1910, 6, 1)).era == "broc")
    #expect(try Self.calendar("buddhist").date(epochDays: 0).year == 2513)
    #expect(try !Self.calendar("dangi").supportsEras)
  }

  @Test func leapYearsHaveMoreDaysOrMoreMonths() throws {
    let islamic = try Self.calendar("islamic-civil").date(epochDays: Self.epochDays(1970, 6, 1))
    #expect(islamic.year == 1390 && islamic.daysInYear == 355 && islamic.inLeapYear)
    #expect(try !Self.calendar("islamic-civil").date(epochDays: 0).inLeapYear)
    #expect(try Self.calendar("coptic").date(epochDays: Self.epochDays(2023, 9, 1)).inLeapYear)
    #expect(try Self.calendar("coptic").date(epochDays: 0).monthsInYear == 13)
  }

  @Test func integersGoBackToTheSameDay() throws {
    let calendar = try Self.calendar("chinese")
    let epochDays = Self.epochDays(2025, 8, 1)
    #expect(calendar.epochDays(year: 2025, month: 7, day: 8) == epochDays)
    #expect(calendar.epochDays(year: 2025, month: 14, day: 1) == nil)
    #expect(calendar.epochDays(year: 2025, month: 7, day: 30) == nil)
  }
}

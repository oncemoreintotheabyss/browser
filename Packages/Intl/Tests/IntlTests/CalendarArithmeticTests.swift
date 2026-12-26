import Intl
import Testing

@Suite struct CalendarArithmeticTests {
  static func calendar(_ identifier: String) throws -> CalendarSystem {
    try #require(CalendarSystem(identifier))
  }

  static let adarI = MonthCode(number: 5, isLeap: true)
  static let adar = MonthCode(number: 6, isLeap: false)

  @Test func aLeapMonthAYearLacksConstrainsToItsCommonMonth() throws {
    let hebrew = try Self.calendar("hebrew")
    #expect(hebrew.constrained(Self.adarI, year: 5785) == Self.adar)
    #expect(hebrew.ordinal(of: Self.adar, year: 5784) == 7)
    #expect(hebrew.isValidMonthCode(Self.adarI))
    #expect(!hebrew.isValidMonthCode(MonthCode(number: 13, isLeap: false)))
    let chinese = try Self.calendar("chinese")
    #expect(chinese.constrained(MonthCode(number: 6, isLeap: true), year: 2024) == Self.adar)
  }

  @Test func addingAYearToAdarIClampsOrRejects() throws {
    let hebrew = try Self.calendar("hebrew")
    let adarIThirtieth = try #require(
      hebrew.epochDays(year: 5784, month: 6, monthCode: Self.adarI, day: 30, overflow: .reject))
    let year = CalendarDuration(years: 1)
    let added = try #require(hebrew.adding(year, to: adarIThirtieth, overflow: .constrain))
    let date = hebrew.date(epochDays: added)
    #expect(date.year == 5785 && date.monthCode == Self.adar && date.day == 29)
    #expect(hebrew.adding(year, to: adarIThirtieth, overflow: .reject) == nil)
  }

  @Test func balancingCarriesMonthsAndDays() throws {
    let hebrew = try Self.calendar("hebrew")
    let balanced = hebrew.balanced(CalendarIntegers(year: 5784, month: 14, day: 0))
    #expect(balanced == CalendarIntegers(year: 5784, month: 13, day: 29))
  }

  @Test func theDifferenceCountsTheCalendarsYearsAndMonths() throws {
    let chinese = try Self.calendar("chinese")
    let newYear2025 = try #require(chinese.epochDays(year: 2025, month: 1, day: 1))
    let newYear2026 = try #require(chinese.epochDays(year: 2026, month: 1, day: 1))
    #expect(
      chinese.difference(from: newYear2025, to: newYear2026, largestUnit: .year)
        == CalendarDuration(years: 1))
    #expect(
      chinese.difference(from: newYear2026, to: newYear2025, largestUnit: .month)
        == CalendarDuration(months: -13))
    #expect(
      chinese.difference(from: newYear2025, to: newYear2025 + 10, largestUnit: .week)
        == CalendarDuration(weeks: 1, days: 3))
  }

  @Test func aMonthAndDayTakeTheLatestReferenceDayUpTo1972() throws {
    let hebrew = try Self.calendar("hebrew")
    let adarI = try #require(
      hebrew.referenceEpochDays(monthCode: Self.adarI, day: 1, overflow: .reject))
    #expect(adarI == 37)
    let chinese = try Self.calendar("chinese")
    let newYear = MonthCode(number: 1, isLeap: false)
    #expect(chinese.referenceEpochDays(monthCode: newYear, day: 1, overflow: .reject) == 775)
    let leapFirst = MonthCode(number: 1, isLeap: true)
    #expect(chinese.referenceEpochDays(monthCode: leapFirst, day: 1, overflow: .reject) == nil)
    #expect(chinese.referenceEpochDays(monthCode: leapFirst, day: 1, overflow: .constrain) == 775)
    #expect(hebrew.referenceEpochDays(monthCode: Self.adar, day: 30, overflow: .reject) == nil)
  }
}

import Intl
import Testing

@Suite struct EthiopicCalendarTests {
  @Test func theAmeteMihretEraStartsOnTheTwentyNinthOfAugustOfJulianEight() throws {
    let ethiopic = try CalendarSystemTests.calendar("ethiopic")
    let epoch = CalendarSystemTests.epochDays(8, 8, 29)
    #expect(ethiopic.epochDays(year: 1, month: 1, day: 1) == epoch)
    let date = ethiopic.date(epochDays: epoch)
    #expect(date.year == 1 && date.era == "am" && date.eraYear == 1)
    let dayBefore = ethiopic.date(epochDays: epoch - 1)
    #expect(dayBefore.year == 0 && dayBefore.era == "aa" && dayBefore.eraYear == 5500)
    #expect(dayBefore.month == 13 && dayBefore.day == 5)
  }

  @Test func ameteAlemYearsCountFromFiveThousandFiveHundredYearsEarlier() throws {
    let ethioaa = try CalendarSystemTests.calendar("ethioaa")
    let epoch = CalendarSystemTests.epochDays(8, 8, 29)
    #expect(ethioaa.epochDays(year: 5501, month: 1, day: 1) == epoch)
    #expect(ethioaa.date(epochDays: 0).year == 7462)
  }

  @Test func yearsAtAndBeforeTheEpochsGoBackToTheSameDay() throws {
    for name in ["ethioaa", "ethiopic"] {
      let calendar = try CalendarSystemTests.calendar(name)
      for year in [-5502, -5501, -5500, -2, -1, 0, 1, 2] {
        let start = try #require(calendar.epochDays(year: year, month: 1, day: 1))
        let next = try #require(calendar.epochDays(year: year + 1, month: 1, day: 1))
        #expect(calendar.date(epochDays: start).year == year)
        #expect([365, 366].contains(next - start))
        let fromFields = calendar.epochDays(
          year: year, month: 1, monthCode: MonthCode(number: 1, isLeap: false), day: 1,
          overflow: .reject)
        #expect(fromFields == start, "\(name) \(year)")
      }
    }
  }
}

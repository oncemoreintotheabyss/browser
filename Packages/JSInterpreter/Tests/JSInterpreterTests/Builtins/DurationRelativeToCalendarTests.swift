import Testing

/// Duration's round, total, and compare reckon a relativeTo date's years
/// and months in its own calendar.
@Suite struct DurationRelativeToCalendarTests {
  /// 5784, a Hebrew leap year of 383 days, starts on 2023-09-16.
  static let hebrewNewYear = "'2023-09-16[u-ca=hebrew]'"

  @Test func totalCountsTheCalendarsDays() {
    let source =
      "Temporal.Duration.from({ years: 1 }).total({ unit: 'days', relativeTo: \(Self.hebrewNewYear) })"
    #expect(evaluate(source) == "383")
  }

  @Test func aPlainDateKeepsItsCalendar() {
    let relativeTo = "Temporal.PlainDate.from(\(Self.hebrewNewYear))"
    let source =
      "Temporal.Duration.from({ years: 1 }).total({ unit: 'days', relativeTo: \(relativeTo) })"
    #expect(evaluate(source) == "383")
  }

  @Test func aPropertyBagReadsItsCalendarsFields() {
    let bag = "{ calendar: 'hebrew', year: 5784, monthCode: 'M01', day: 1 }"
    let source = "Temporal.Duration.from({ years: 1 }).total({ unit: 'days', relativeTo: \(bag) })"
    #expect(evaluate(source) == "383")
  }

  @Test func roundBalancesInTheCalendar() {
    let options = "{ largestUnit: 'years', relativeTo: \(Self.hebrewNewYear) }"
    let source = "Temporal.Duration.from({ days: 383 }).round(\(options)).toString()"
    #expect(evaluate(source) == "P1Y")
  }

  @Test func compareCountsTheCalendarsDays() {
    let options = "{ relativeTo: \(Self.hebrewNewYear) }"
    let source = "Temporal.Duration.compare({ years: 1 }, { days: 383 }, \(options))"
    #expect(evaluate(source) == "0")
  }

  @Test func aWindowStartingAtTheOriginStartsAtItsExactTime() {
    let relativeTo = "'2025-11-02T01:00:00-08:00[America/Vancouver]'"
    let source =
      "Temporal.Duration.from({ hours: 2 }).total({ unit: 'days', relativeTo: \(relativeTo) }) * 24"
    #expect(evaluate(source) == "2")
  }

  @Test func aZonedRelativeToKeepsItsCalendar() {
    let relativeTo = "'2023-09-16T00:00[UTC][u-ca=hebrew]'"
    let source =
      "Temporal.Duration.from({ years: 1 }).total({ unit: 'days', relativeTo: \(relativeTo) })"
    #expect(evaluate(source) == "383")
  }
}

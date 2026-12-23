import Testing

/// ParseTemporalTimeZoneString's time, year-month, and month-day forms
/// (Temporal), through ToTemporalTimeZoneIdentifier.
@Suite struct TemporalTimeZoneStringTests {
  @Test(arguments: [
    ("12:00[Europe/Paris]", "Europe/Paris"),
    ("T12:00+01:00", "+01:00"),
    ("12:00:00-05:30[-05:30]", "-05:30"),
    ("2020-01[+01:00]", "+01:00"),
    ("202001[UTC]", "UTC"),
    ("01-15[Asia/Tokyo]", "Asia/Tokyo"),
    ("--01-15[-03:00]", "-03:00"),
  ])
  func zoneOfString(_ string: String, _ expected: String) {
    let instant = "Temporal.Instant.fromEpochMilliseconds(0)"
    let source = "\(instant).toZonedDateTimeISO('\(string)').timeZoneId"
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: ["2020-01", "01-15", "12:00", "2020-01[u-ca=iso8601]"])
  func stringWithoutAZoneIsRejected(_ string: String) {
    let source = "try { Temporal.Now.plainDateISO('\(string)') } catch (error) { error.name }"
    #expect(evaluate(source) == "RangeError")
  }
}

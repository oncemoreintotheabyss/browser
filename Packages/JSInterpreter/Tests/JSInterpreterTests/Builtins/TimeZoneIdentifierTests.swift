import Testing

/// Time zone identifiers as ECMA-402's available named time zones:
/// IANA's names only, in IANA's case, equal by their primary identifier.
@Suite struct TimeZoneIdentifierTests {
  static func zoneID(_ identifier: String) -> String? {
    evaluate(
      "try { new Temporal.ZonedDateTime(0n, '\(identifier)').timeZoneId } catch (error) { error.name }"
    )
  }

  @Test func namesTakeIANAsCase() {
    #expect(Self.zoneID("america/new_york") == "America/New_York")
    #expect(Self.zoneID("ASIA/CALCUTTA") == "Asia/Calcutta")
    #expect(Self.zoneID("etc/utc") == "Etc/UTC")
  }

  @Test func abbreviationsAreNotTimeZones() {
    #expect(Self.zoneID("PST") == "RangeError")
    #expect(Self.zoneID("IST") == "RangeError")
  }

  @Test func aLinkEqualsItsZone() {
    let source = """
      new Temporal.ZonedDateTime(0n, 'Asia/Calcutta')
        .equals(new Temporal.ZonedDateTime(0n, 'Asia/Kolkata'))
      """
    #expect(evaluate(source) == "true")
    let unrelated = """
      new Temporal.ZonedDateTime(0n, 'Asia/Tokyo')
        .equals(new Temporal.ZonedDateTime(0n, 'Asia/Kolkata'))
      """
    #expect(evaluate(unrelated) == "false")
  }

  @Test func dateTimeFormatTakesIANAsNamesOnly() {
    let resolved =
      "new Intl.DateTimeFormat('en', { timeZone: 'europe/paris' }).resolvedOptions().timeZone"
    #expect(evaluate(resolved) == "Europe/Paris")
    let abbreviation =
      "try { new Intl.DateTimeFormat('en', { timeZone: 'PST' }) } catch (error) { error.name }"
    #expect(evaluate(abbreviation) == "RangeError")
  }

  @Test func supportedTimeZonesArePrimaryIdentifiers() {
    let source = """
      const zones = Intl.supportedValuesOf('timeZone');
      [zones.includes('Asia/Kolkata'), zones.includes('Asia/Calcutta')].join()
      """
    #expect(evaluate(source) == "true,false")
  }
}

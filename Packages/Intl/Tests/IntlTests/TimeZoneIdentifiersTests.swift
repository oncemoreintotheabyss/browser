import Intl
import Testing

@Suite struct TimeZoneIdentifiersTests {
  @Test func aZoneIsItsOwnPrimary() throws {
    let zone = try #require(TimeZoneIdentifiers.available("America/New_York"))
    #expect(zone.identifier == "America/New_York")
    #expect(zone.primaryIdentifier == "America/New_York")
  }

  @Test func aLinkNamesItsZoneAsPrimary() throws {
    let link = try #require(TimeZoneIdentifiers.available("Asia/Calcutta"))
    #expect(link.identifier == "Asia/Calcutta")
    #expect(link.primaryIdentifier == "Asia/Kolkata")
    #expect(TimeZoneIdentifiers.available("EST5EDT")?.primaryIdentifier == "America/New_York")
  }

  @Test func namesMatchWhateverTheirCase() {
    let zone = TimeZoneIdentifiers.available("america/argentina/buenos_aires")
    #expect(zone?.identifier == "America/Argentina/Buenos_Aires")
    #expect(TimeZoneIdentifiers.available("etc/gmt+5")?.identifier == "Etc/GMT+5")
  }

  @Test func theUTCAndGMTNamesAreUTC() {
    for name in ["UTC", "Etc/UTC", "Etc/GMT", "GMT", "Zulu"] {
      #expect(TimeZoneIdentifiers.available(name)?.primaryIdentifier == "UTC")
    }
  }

  @Test func abbreviationsAndUnknownNamesAreNotAvailable() {
    for name in ["PST", "CST", "IST", "Etc/Unknown", "Mars/Olympus_Mons", ""] {
      #expect(TimeZoneIdentifiers.available(name) == nil)
    }
  }

  @Test func thePrimaryIdentifiersAreSortedWithoutLinks() {
    let primaries = TimeZoneIdentifiers.primaryIdentifiers
    #expect(primaries == primaries.sorted())
    #expect(primaries.contains("Asia/Kolkata") && !primaries.contains("Asia/Calcutta"))
    #expect(primaries.contains("UTC") && !primaries.contains("Etc/UTC"))
  }
}

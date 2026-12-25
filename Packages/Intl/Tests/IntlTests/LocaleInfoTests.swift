import Intl
import Testing

@Suite struct LocaleInfoTests {
  static func tag(_ text: String) throws -> LanguageTag {
    try #require(LanguageTag(parsing: text)).canonicalized
  }

  @Test func calendarsComeFromTheRegionInPreferenceOrder() throws {
    #expect(
      LocaleInfo.calendars(of: try Self.tag("fa"))
        == LocaleInfo.calendars(of: try Self.tag("fa-IR")))
    #expect(LocaleInfo.calendars(of: try Self.tag("fa-IR")).first == "persian")
    #expect(LocaleInfo.calendars(of: try Self.tag("eo")) == ["gregory"])
    #expect(LocaleInfo.calendars(of: try Self.tag("th-u-ca-gregory")) == ["gregory"])
  }

  @Test func theRegionOverrideComesBeforeTheRegionAndTheSubdivision() throws {
    let overridden = try Self.tag("fa-JP-u-sd-inka-rg-thzzzz")
    #expect(LocaleInfo.calendars(of: overridden) == LocaleInfo.calendars(of: try Self.tag("fa-TH")))
    let subdivided = try Self.tag("fa-u-sd-inka")
    #expect(LocaleInfo.weekInfo(of: subdivided) == LocaleInfo.weekInfo(of: try Self.tag("fa-IN")))
  }

  @Test func collationsAreTheRootOnes() throws {
    #expect(LocaleInfo.collations(of: try Self.tag("de")) == ["emoji", "eor"])
    #expect(LocaleInfo.collations(of: try Self.tag("de-u-co-phonebk")) == ["phonebk"])
  }

  @Test func hourCyclesPreferTheLanguageInTheRegion() throws {
    #expect(LocaleInfo.hourCycles(of: try Self.tag("en-US")) == ["h12", "h23"])
    #expect(
      LocaleInfo.hourCycles(of: try Self.tag("fr-CA"))
        != LocaleInfo.hourCycles(of: try Self.tag("und-CA")))
    #expect(LocaleInfo.hourCycles(of: try Self.tag("en-u-hc-h11")) == ["h11"])
  }

  @Test func numberingSystemsComeFromTheLongestPrefixWithData() throws {
    #expect(LocaleInfo.numberingSystems(of: try Self.tag("en")) == ["latn"])
    #expect(LocaleInfo.numberingSystems(of: try Self.tag("ar")) == ["latn", "arab"])
    #expect(LocaleInfo.numberingSystems(of: try Self.tag("ar-SA")) == ["arab"])
    #expect(LocaleInfo.numberingSystems(of: try Self.tag("tlh")) == ["latn"])
    #expect(LocaleInfo.numberingSystems(of: try Self.tag("en-u-nu-true")) == [""])
  }

  @Test func timeZonesNeedARegion() throws {
    #expect(LocaleInfo.timeZones(of: try Self.tag("en")) == nil)
    let zones = try #require(LocaleInfo.timeZones(of: try Self.tag("en-US")))
    #expect(zones.contains("America/New_York") && zones == zones.sorted())
    #expect(
      try #require(LocaleInfo.timeZones(of: try Self.tag("es-AR"))).contains(
        "America/Argentina/Buenos_Aires"))
  }

  @Test func textDirectionComesFromTheScript() throws {
    #expect(LocaleInfo.textDirection(of: try Self.tag("ar")) == "rtl")
    #expect(LocaleInfo.textDirection(of: try Self.tag("en")) == "ltr")
    #expect(LocaleInfo.textDirection(of: try Self.tag("pa-PK")) == "rtl")
    #expect(LocaleInfo.textDirection(of: try Self.tag("en-Zyyy")) == nil)
    #expect(LocaleInfo.textDirection(of: try Self.tag("en-Qaaq")) == nil)
  }

  @Test func weekInfoComesFromTheRegion() throws {
    #expect(
      LocaleInfo.weekInfo(of: try Self.tag("en-US")) == WeekInfo(firstDay: 7, weekend: [6, 7]))
    #expect(LocaleInfo.weekInfo(of: try Self.tag("fa-IR")) == WeekInfo(firstDay: 6, weekend: [5]))
    #expect(LocaleInfo.weekInfo(of: try Self.tag("en-u-fw-wed")).firstDay == 3)
  }
}

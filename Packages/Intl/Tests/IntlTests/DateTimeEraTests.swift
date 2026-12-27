import Intl
import Testing

@Suite struct DateTimeEraTests {
  /// 0600-06-15T00:00Z, before the Hijra.
  static let beforeHijra = -43_218_748_800_000.0
  /// 0250-06-15T00:00Z, before the Coptic epoch.
  static let beforeDiocletian = -54_263_692_800_000.0
  /// 2025-06-15T00:00Z.
  static let recent = 1_749_945_600_000.0

  static func parts(_ calendar: String, _ time: Double, era: String = "long")
    -> [DateTimeFormatPart]
  {
    DateTimeFormat(
      DateTimeFormatOptions(
        locale: "en", calendar: calendar, numberingSystem: "latn", timeZone: "UTC",
        hourCycle: nil, components: DateTimeComponents(era: era, year: "numeric"))
    ).parts(ofEpochMilliseconds: time)
  }

  static func field(_ type: DateTimeFormatPartType, of parts: [DateTimeFormatPart]) -> String? {
    parts.first { $0.type == type }?.value
  }

  @Test(arguments: ["islamic-civil", "islamic-tbla", "islamic-umalqura"])
  func islamicYearsBeforeTheHijraAreBeforeHijrah(calendar: String) {
    let before = Self.parts(calendar, Self.beforeHijra)
    #expect(Self.field(.era, of: before) == "Before Hijrah")
    #expect(Self.field(.year, of: before) == "23")
    #expect(Self.field(.era, of: Self.parts(calendar, Self.recent)) == "Anno Hegirae")
    #expect(Self.field(.era, of: Self.parts(calendar, Self.beforeHijra, era: "short")) == "BH")
  }

  @Test func copticYearsBeforeTheEpochStayInTheOneEra() {
    let before = Self.parts("coptic", Self.beforeDiocletian)
    #expect(Self.field(.era, of: before) == "Anno Martyrum")
    #expect(Self.field(.year, of: before) == "-34")
    #expect(Self.field(.era, of: Self.parts("coptic", Self.recent)) == "Anno Martyrum")
  }

  @Test func gregorianErasAreFoundations() {
    let parts = Self.parts("gregory", Self.beforeHijra)
    #expect(Self.field(.era, of: parts) == "Anno Domini")
    #expect(Self.field(.year, of: parts) == "600")
  }
}

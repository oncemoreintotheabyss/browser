/// A calendar's eras: which one a date falls in, and the arithmetic year of
/// an era and year.
///
/// Intl era and monthCode: <https://tc39.es/proposal-intl-era-monthcode/#sec-calendarsupportsera>
extension CalendarSystem {
  /// CalendarSupportsEra.
  public var supportsEras: Bool { !eras.isEmpty }

  /// CalendarHasMidYearEras.
  public var hasMidYearEras: Bool { identifier == "japanese" }

  /// CanonicalizeEraInCalendar: the era a name or alias names, or nil.
  public func canonicalEra(_ name: String) -> String? {
    eras.first { $0.name == name || $0.aliases.contains(name) }?.name
  }

  /// CalendarDateArithmeticYearForEraYear, or nil for an era the calendar
  /// does not have.
  public func arithmeticYear(era name: String, eraYear: Int) -> Int? {
    eras.first { $0.name == name || $0.aliases.contains(name) }?.arithmeticYear(eraYear: eraYear)
  }

  /// The era a day falls in, in its arithmetic year.
  func era(year: Int, epochDays: Int) -> CalendarEra? {
    guard identifier == "japanese" else {
      if eras.count < 2 { return eras.first }
      return year >= 1 ? eras[0] : eras[1]
    }
    if let index = Self.japaneseEraStarts.firstIndex(where: { epochDays >= $0 }) {
      return eras[index]
    }
    return year >= 1 ? eras[5] : eras[6]
  }

  /// The first days of the Japanese eras from Meiji on, latest first, in
  /// days since 1970-01-01; Meiji's is 1873-01-01, where the calendar
  /// stops following the Gregorian eras.
  private static let japaneseEraStarts = [
    ISOCalendarDays.epochDays(year: 2019, month: 5, day: 1),
    ISOCalendarDays.epochDays(year: 1989, month: 1, day: 8),
    ISOCalendarDays.epochDays(year: 1926, month: 12, day: 25),
    ISOCalendarDays.epochDays(year: 1912, month: 7, day: 30),
    ISOCalendarDays.epochDays(year: 1873, month: 1, day: 1),
  ]
}

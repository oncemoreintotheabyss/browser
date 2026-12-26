/// What each calendar of the Intl era and monthCode proposal's Table 1 is
/// made of: its years, its eras from Table 2, and how its leap years show.
///
/// Intl era and monthCode: <https://tc39.es/proposal-intl-era-monthcode/#sec-calendar-types>
extension CalendarSystem {
  struct Definition: Sendable {
    let years: any CalendarYears
    var eras: [CalendarEra] = []
    var isLunisolar = false
    var commonYearDays = 365
  }

  static let definitions: [String: Definition] = [
    "buddhist": Definition(
      years: ISOCalendarYears(epochYear: -543), eras: [CalendarEra("be", .epoch)]),
    "chinese": Definition(
      years: FoundationCalendarYears(.chinese, .cycles), isLunisolar: true),
    "coptic": Definition(
      years: FoundationCalendarYears(.coptic, .backwardEra), eras: [CalendarEra("am", .epoch)]),
    "dangi": Definition(
      years: FoundationCalendarYears(.dangi, .cycles), isLunisolar: true),
    "ethioaa": Definition(
      years: FoundationCalendarYears(.ethiopicAmeteAlem, .plain),
      eras: [CalendarEra("aa", .epoch)]),
    "ethiopic": Definition(
      years: FoundationCalendarYears(.ethiopicAmeteMihret, .forwardEra(offset: 5500)),
      eras: [CalendarEra("am", .epoch), CalendarEra("aa", .offset(-5499))]),
    "gregory": Definition(
      years: ISOCalendarYears(epochYear: 0),
      eras: [
        CalendarEra("ce", aliases: ["ad"], .epoch), CalendarEra("bce", aliases: ["bc"], .negative),
      ]
    ),
    "hebrew": Definition(
      years: FoundationCalendarYears(.hebrew, .hebrew), eras: [CalendarEra("am", .epoch)],
      isLunisolar: true),
    "indian": Definition(
      years: FoundationCalendarYears(.indian, .plain), eras: [CalendarEra("shaka", .epoch)]),
    "islamic-civil": islamic(FoundationCalendarYears(.islamicCivil, .plain)),
    "islamic-tbla": islamic(FoundationCalendarYears(.islamicTabular, .plain)),
    "islamic-umalqura": islamic(FoundationCalendarYears(.islamicUmmAlQura, .plain)),
    "japanese": Definition(years: ISOCalendarYears(epochYear: 0), eras: japaneseEras),
    "persian": Definition(
      years: FoundationCalendarYears(.persian, .plain), eras: [CalendarEra("ap", .epoch)]),
    "roc": Definition(
      years: ISOCalendarYears(epochYear: 1911),
      eras: [CalendarEra("roc", .epoch), CalendarEra("broc", .negative)]),
  ]

  /// The calendar names that are aliases, by the name they stand for.
  public static let aliases = ["ethiopic-amete-alem": "ethioaa", "islamicc": "islamic-civil"]

  private static func islamic(_ years: FoundationCalendarYears) -> Definition {
    Definition(
      years: years, eras: [CalendarEra("ah", .epoch), CalendarEra("bh", .negative)],
      commonYearDays: 354)
  }

  /// The Japanese eras, latest first; the last two are the Gregorian ones,
  /// which dates up to 1872 fall in.
  static let japaneseEras = [
    CalendarEra("reiwa", .offset(2019)), CalendarEra("heisei", .offset(1989)),
    CalendarEra("showa", .offset(1926)), CalendarEra("taisho", .offset(1912)),
    CalendarEra("meiji", .offset(1868)), CalendarEra("ce", aliases: ["ad"], .epoch),
    CalendarEra("bce", aliases: ["bc"], .negative),
  ]
}

import Foundation

/// The era and year fields of the calendars whose eras Foundation counts
/// otherwise than the Intl era and monthCode proposal: the Islamic years
/// before the Hijra, which Foundation counts below zero in its one era, and
/// the Coptic years before the epoch, which it puts in an era without a
/// name.
///
/// Intl era and monthCode: <https://tc39.es/proposal-intl-era-monthcode/#sec-calendarsupportsera>
extension DateTimeFormat {
  /// For each such calendar, the position in Foundation's era symbols of
  /// each of the proposal's eras.
  static let foundationEraSymbolIndexes: [String: [String: Int]] = [
    "coptic": ["am": 1],
    "islamic-civil": ["ah": 0, "bh": 1],
    "islamic-tbla": ["ah": 0, "bh": 1],
    "islamic-umalqura": ["ah": 0, "bh": 1],
  ]

  /// An era or year field's text by the proposal's eras, or nil where
  /// Foundation's is right: another field, or another calendar.
  func proposalEraFieldText(
    letter: Character, count: Int, at date: Date, formatter: DateFormatter
  ) -> String? {
    guard letter == "G" || letter == "y",
      let indexes = Self.foundationEraSymbolIndexes[options.calendar],
      let calendar = CalendarSystem(options.calendar)
    else { return nil }
    let offset = formatter.timeZone.secondsFromGMT(for: date)
    let localSeconds = date.timeIntervalSince1970 + Double(offset)
    let calendarDate = calendar.date(epochDays: Int((localSeconds / 86_400).rounded(.down)))
    guard let era = calendarDate.era, let eraYear = calendarDate.eraYear,
      let index = indexes[era]
    else { return nil }
    if letter == "y" { return yearText(eraYear, count: count) }
    let symbols = (count == 4 ? formatter.longEraSymbols : formatter.eraSymbols) ?? []
    return symbols.indices.contains(index) ? symbols[index] : nil
  }

  /// A year as the pattern's `y` letters write it in the numbering system:
  /// its last two digits for `yy`, else at least as many digits as letters.
  private func yearText(_ year: Int, count: Int) -> String {
    var digits = String(abs(year))
    if count == 2 {
      digits = String(digits.suffix(2))
    }
    if digits.count < count {
      digits = String(repeating: "0", count: count - digits.count) + digits
    }
    if let systemDigits = NumberingSystems.digits(of: options.numberingSystem) {
      digits = String(digits.compactMap { $0.wholeNumberValue.map { systemDigits[$0] } })
    }
    return year < 0 ? "-" + digits : digits
  }
}

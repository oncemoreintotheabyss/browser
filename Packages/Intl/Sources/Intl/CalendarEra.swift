/// One of a calendar's eras, a row of the Intl era and monthCode
/// proposal's Table 2.
///
/// Intl era and monthCode: <https://tc39.es/proposal-intl-era-monthcode/#sec-calendarsupportsera>
struct CalendarEra: Sendable {
  /// How the era's years count from the arithmetic year.
  enum Kind: Sendable {
    /// The era's year is the arithmetic year.
    case epoch
    /// The era's year 1 is the arithmetic year 0, counting back.
    case negative
    /// The era's year 1 is the arithmetic year `offset`.
    case offset(Int)
  }

  let name: String
  let aliases: [String]
  let kind: Kind

  init(_ name: String, aliases: [String] = [], _ kind: Kind) {
    self.name = name
    self.aliases = aliases
    self.kind = kind
  }

  /// CalendarDateArithmeticYearForEraYear for this era.
  func arithmeticYear(eraYear: Int) -> Int {
    switch kind {
    case .epoch: eraYear
    case .negative: 1 - eraYear
    case .offset(let offset): offset + eraYear - 1
    }
  }

  /// The year in this era of an arithmetic year.
  func eraYear(of year: Int) -> Int {
    switch kind {
    case .epoch: year
    case .negative: 1 - year
    case .offset(let offset): year - offset + 1
    }
  }
}

/// One year of a calendar: its months in order, each by its first day,
/// counted in days since 1970-01-01, its length, and its month code.
struct CalendarYear: Sendable {
  struct Month: Sendable {
    let start: Int
    let length: Int
    let code: MonthCode
  }

  let months: [Month]

  var start: Int { months[0].start }

  var dayCount: Int { months.reduce(0) { $0 + $1.length } }

  /// The position from 1 of the month a day falls in, or nil when the day
  /// is not in this year.
  func month(containing epochDays: Int) -> Int? {
    months.firstIndex { epochDays >= $0.start && epochDays < $0.start + $0.length }.map { $0 + 1 }
  }
}

/// How a calendar lays out its years, each by its arithmetic year.
protocol CalendarYears: Sendable {
  func year(_ year: Int) -> CalendarYear

  /// The arithmetic year a day, counted since 1970-01-01, falls in.
  func year(containing epochDays: Int) -> Int
}

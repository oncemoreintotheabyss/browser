/// The difference between two dates of a calendar.
///
/// Intl era and monthCode: <https://tc39.es/proposal-intl-era-monthcode/#sec-temporal-nonisodateuntil>
extension CalendarSystem {
  /// NonISODateUntil: the years, months, weeks, and days from one day to
  /// another, both counted since 1970-01-01, none larger than
  /// `largestUnit`.
  public func difference(from one: Int, to two: Int, largestUnit: CalendarDurationUnit)
    -> CalendarDuration
  {
    let sign = one < two ? 1 : -1
    guard one != two else { return CalendarDuration() }
    let from = date(epochDays: one)
    let target = date(epochDays: two)
    var duration = CalendarDuration()
    func grow(_ field: WritableKeyPath<CalendarDuration, Int>) {
      var candidate = duration
      candidate[keyPath: field] = sign
      while !surpasses(sign: sign, from: from, target: target, candidate) {
        duration = candidate
        candidate[keyPath: field] += sign
      }
    }
    if largestUnit == .year { grow(\.years) }
    if largestUnit == .year || largestUnit == .month { grow(\.months) }
    if largestUnit == .week { grow(\.weeks) }
    grow(\.days)
    return duration
  }

  /// NonISODateSurpasses: whether `from` with a duration added goes past
  /// `target` in the direction of `sign`.
  func surpasses(sign: Int, from: CalendarDate, target: CalendarDate, _ duration: CalendarDuration)
    -> Bool
  {
    let year = from.year + duration.years
    if Self.compareSurpasses(
      sign: sign, year: year, month: .code(from.monthCode), day: from.day, target: target)
    {
      return true
    }
    let month = ordinal(of: constrained(from.monthCode, year: year), year: year)
    let monthsAdded = balanced(CalendarIntegers(year: year, month: month + duration.months, day: 1))
    if Self.compareSurpasses(
      sign: sign, year: monthsAdded.year, month: .ordinal(monthsAdded.month), day: from.day,
      target: target)
    {
      return true
    }
    if duration.weeks == 0, duration.days == 0 { return false }
    let endOfMonth = balanced(
      CalendarIntegers(year: monthsAdded.year, month: monthsAdded.month + 1, day: 0))
    let day = min(from.day, endOfMonth.day) + 7 * duration.weeks + duration.days
    let balanced = balanced(
      CalendarIntegers(year: endOfMonth.year, month: endOfMonth.month, day: day))
    return Self.compareSurpasses(
      sign: sign, year: balanced.year, month: .ordinal(balanced.month), day: balanced.day,
      target: target)
  }

  /// A month given by its code or by its position in its year.
  enum MonthReference {
    case code(MonthCode)
    case ordinal(Int)
  }

  /// CompareSurpasses: whether a year, month, and day are past `target`
  /// in the direction of `sign`, comparing the first of them that differs.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-comparesurpasses>
  static func compareSurpasses(
    sign: Int, year: Int, month: MonthReference, day: Int, target: CalendarDate
  ) -> Bool {
    if year != target.year { return sign * (year - target.year) > 0 }
    switch month {
    case .code(let code) where code != target.monthCode:
      let order = Self.order(code) - Self.order(target.monthCode)
      return sign * order > 0
    case .ordinal(let ordinal) where ordinal != target.month:
      return sign * (ordinal - target.month) > 0
    default:
      return sign * (day - target.day) > 0
    }
  }

  /// A month code's place in code unit order: `M05` before `M05L` before
  /// `M06`.
  private static func order(_ code: MonthCode) -> Int { code.number * 2 + (code.isLeap ? 1 : 0) }
}

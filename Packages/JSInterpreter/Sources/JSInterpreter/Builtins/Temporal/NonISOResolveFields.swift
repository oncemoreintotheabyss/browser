import Intl
import JSHeap

extension JSRuntime {
  /// NonISOResolveFields: the fields checked for what `type` needs, the
  /// era and era year merged into the year, and the month code into the
  /// month where there is a year.
  ///
  /// Intl era and monthCode: <https://tc39.es/proposal-intl-era-monthcode/#sec-temporal-nonisoresolvefields>
  mutating func resolveFields(
    _ fields: CalendarFields, _ system: CalendarSystem, _ type: FieldsType
  )
    throws(JSThrow) -> CalendarFields
  {
    try requireFields(fields, system, type)
    var resolved = fields
    if system.supportsEras, let era = fields.era, let eraYear = fields.eraYear {
      guard
        let year = system.arithmeticYear(era: era, eraYear: Self.clampedInteger(eraYear))
      else { throw makeError(.rangeError, "\(era) is not an era of the calendar") }
      if let given = fields.year, given != Double(year) {
        throw makeError(.rangeError, "year and eraYear do not agree")
      }
      resolved.year = Double(year)
    }
    resolved.era = nil
    resolved.eraYear = nil
    try resolveMonthCode(&resolved, system)
    return resolved
  }

  /// NonISOResolveFields' TypeErrors: a year, or an era and era year,
  /// where `type` or the fields need one, both of era and era year or
  /// neither, a day where `type` needs one, and a month or month code.
  private mutating func requireFields(
    _ fields: CalendarFields, _ system: CalendarSystem, _ type: FieldsType
  ) throws(JSThrow) {
    let needsYear = type != .monthDay || fields.monthCode == nil || fields.month != nil
    let hasEraYear = system.supportsEras && fields.era != nil && fields.eraYear != nil
    if needsYear, fields.year == nil, !hasEraYear {
      throw makeError(.typeError, "year, or era and eraYear, are required")
    }
    if system.supportsEras, (fields.era == nil) != (fields.eraYear == nil) {
      throw makeError(.typeError, "era and eraYear go together")
    }
    if type != .yearMonth, fields.day == nil { throw makeError(.typeError, "day is required") }
    if fields.month == nil, fields.monthCode == nil {
      throw makeError(.typeError, "month or monthCode is required")
    }
  }

  /// NonISOResolveFields' month code: one the calendar has, and where
  /// there is a year, the month it is in that year, constrained, which
  /// a month given must agree with.
  private mutating func resolveMonthCode(_ fields: inout CalendarFields, _ system: CalendarSystem)
    throws(JSThrow)
  {
    guard let code = fields.parsedMonthCode else { return }
    guard system.isValidMonthCode(code) else {
      throw makeError(.rangeError, "\(code) is not a month code of the calendar")
    }
    guard let year = fields.year else { return }
    let clampedYear = Self.clampedInteger(year)
    guard (-300_000...300_000).contains(clampedYear) else {
      throw makeError(.rangeError, "The year is out of range")
    }
    let month = system.ordinal(of: system.constrained(code, year: clampedYear), year: clampedYear)
    if let given = fields.month, given != Double(month) {
      throw makeError(.rangeError, "month and monthCode do not agree")
    }
    fields.month = Double(month)
  }
}

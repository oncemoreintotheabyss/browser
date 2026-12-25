import Intl

/// The kinds of Temporal object an Intl.DateTimeFormat formats, each with
/// the format it chooses from the DateTimeFormat's options: its
/// [[TemporalPlainDateFormat]] and the others, worked out when formatting.
enum DateTimeFormatTemporalKind {
  case instant
  case plainDate
  case plainDateTime
  case plainMonthDay
  case plainTime
  case plainYearMonth

  /// The fields of which one asked for makes a format of the kind; with
  /// none of them, the defaults are filled in.
  var requiredFields: Set<DateTimeField> {
    switch self {
    case .instant, .plainDateTime: Self.dateFields.union(Self.timeFields)
    case .plainDate: Self.dateFields
    case .plainMonthDay: [.month, .day]
    case .plainTime: Self.timeFields
    case .plainYearMonth: [.year, .month]
    }
  }

  /// The fields a plain kind takes from the options besides the required
  /// ones; an Instant takes them all.
  var inheritedFields: Set<DateTimeField> {
    switch self {
    case .plainDate, .plainDateTime, .plainYearMonth: [.era]
    case .instant, .plainMonthDay, .plainTime: []
    }
  }

  /// The fields shown as `numeric` when none of the required ones is asked
  /// for.
  var defaultFields: Set<DateTimeField> {
    switch self {
    case .instant, .plainDateTime: [.year, .month, .day, .hour, .minute, .second]
    case .plainDate: [.year, .month, .day]
    case .plainMonthDay: [.month, .day]
    case .plainTime: [.hour, .minute, .second]
    case .plainYearMonth: [.year, .month]
    }
  }

  /// The fields a style's pattern keeps for the kind; a time zone name is
  /// shown only for an exact time.
  var styleFields: Set<DateTimeField> {
    switch self {
    case .instant: Set(DateTimeField.allCases)
    case .plainDate: Self.dateFields.union([.era])
    case .plainDateTime: Self.dateFields.union(Self.timeFields).union([.era])
    case .plainMonthDay: [.month, .day]
    case .plainTime: Self.timeFields
    case .plainYearMonth: [.era, .year, .month]
    }
  }

  static let dateFields: Set<DateTimeField> = [.weekday, .year, .month, .day]
  static let timeFields: Set<DateTimeField> = [
    .dayPeriod, .hour, .minute, .second, .fractionalSecondDigits,
  ]

  /// GetDateTimeFormat for the kind, over the components the options asked
  /// for: nil where they ask only for fields the kind does not show.
  func components(from requested: DateTimeComponents) -> DateTimeComponents? {
    if self == .instant {
      return JSRuntime.withDefaults(requested, required: .any, defaults: .all)
    }
    var format = requested.keeping(requiredFields.union(inheritedFields))
    guard requested.keeping(requiredFields).isEmpty else { return format }
    let anyPresent = !requested.keeping(Self.dateFields.union(Self.timeFields)).isEmpty
    if anyPresent { return nil }
    for field in defaultFields {
      format.set(field, "numeric")
    }
    return format
  }

  /// Whether the kind has a format under the styles: a date for the kinds
  /// with a date, a time for those with a time.
  func acceptsStyles(dateStyle: DateTimeStyle?, timeStyle: DateTimeStyle?) -> Bool {
    switch self {
    case .instant, .plainDateTime: true
    case .plainDate, .plainMonthDay, .plainYearMonth: dateStyle != nil
    case .plainTime: timeStyle != nil
    }
  }
}

/// A component of Table 16.
enum DateTimeField: CaseIterable {
  case day
  case dayPeriod
  case era
  case fractionalSecondDigits
  case hour
  case minute
  case month
  case second
  case timeZoneName
  case weekday
  case year
}

extension DateTimeComponents {
  /// The components among `fields`, the others not shown.
  func keeping(_ fields: Set<DateTimeField>) -> DateTimeComponents {
    var kept = DateTimeComponents()
    if fields.contains(.day) { kept.day = day }
    if fields.contains(.era) { kept.era = era }
    if fields.contains(.month) { kept.month = month }
    if fields.contains(.timeZoneName) { kept.timeZoneName = timeZoneName }
    if fields.contains(.weekday) { kept.weekday = weekday }
    if fields.contains(.year) { kept.year = year }
    keepTime(fields, in: &kept)
    return kept
  }

  /// Copies the time components among `fields` into `kept`.
  private func keepTime(_ fields: Set<DateTimeField>, in kept: inout DateTimeComponents) {
    if fields.contains(.dayPeriod) { kept.dayPeriod = dayPeriod }
    if fields.contains(.fractionalSecondDigits) {
      kept.fractionalSecondDigits = fractionalSecondDigits
    }
    if fields.contains(.hour) { kept.hour = hour }
    if fields.contains(.minute) { kept.minute = minute }
    if fields.contains(.second) { kept.second = second }
  }

  /// Shows a field of a date or a time as `value`.
  mutating func set(_ field: DateTimeField, _ value: String) {
    switch field {
    case .day: day = value
    case .hour: hour = value
    case .minute: minute = value
    case .month: month = value
    case .second: second = value
    case .year: year = value
    case .dayPeriod, .era, .fractionalSecondDigits, .timeZoneName, .weekday: break
    }
  }
}

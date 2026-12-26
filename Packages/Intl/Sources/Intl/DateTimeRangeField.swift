import Foundation

/// The fields two dates are compared by for a range, largest first:
/// ECMA-402's Table 6 of range pattern fields.
///
/// ECMA-402 section 11.5.8: <https://tc39.es/ecma402/#sec-partitiondatetimerangepattern>
enum DateTimeRangeField: Int, CaseIterable, Comparable {
  case era
  case year
  case month
  case day
  case amPm
  case dayPeriod
  case hour
  case minute
  case second
  case fractionalSecond

  /// The fields of the time of day.
  static let timeFields: [DateTimeRangeField] = [
    .amPm, .dayPeriod, .hour, .minute, .second, .fractionalSecond,
  ]

  /// Larger fields come first.
  static func < (lhs: DateTimeRangeField, rhs: DateTimeRangeField) -> Bool {
    lhs.rawValue < rhs.rawValue
  }

  /// The field a CLDR interval format's greatest difference names, such as
  /// `M` for the month.
  init?(differenceLetter letter: Character) {
    switch letter {
    case "G": self = .era
    case "y": self = .year
    case "M": self = .month
    case "d": self = .day
    case "a": self = .amPm
    case "B": self = .dayPeriod
    case "h", "H", "K", "k": self = .hour
    case "m": self = .minute
    case "s": self = .second
    default: return nil
    }
  }

  /// The field's value at a time, as a string to compare: the local time's
  /// field, `am` or `pm`, the day period's name, or the fraction of a
  /// second to the digits shown.
  func value(at date: Date, formatter: DateFormatter, fractionalDigits: Int) -> String {
    let calendar = formatter.calendar ?? Calendar(identifier: .gregorian)
    let parts = calendar.dateComponents(
      [.era, .year, .month, .day, .hour, .minute, .second], from: date)
    switch self {
    case .era: return "\(parts.era ?? 0)"
    case .year: return "\(parts.year ?? 0)"
    case .month: return "\(parts.month ?? 0)"
    case .day: return "\(parts.day ?? 0)"
    case .amPm: return (parts.hour ?? 0) < 12 ? "am" : "pm"
    case .dayPeriod:
      formatter.dateFormat = "B"
      return formatter.string(from: date)
    case .hour: return "\(parts.hour ?? 0)"
    case .minute: return "\(parts.minute ?? 0)"
    case .second: return "\(parts.second ?? 0)"
    case .fractionalSecond:
      let milliseconds = (date.timeIntervalSince1970 * 1000).rounded(.down)
      let withinSecond = milliseconds - (milliseconds / 1000).rounded(.down) * 1000
      let scale = pow(10, Double(fractionalDigits - 3))
      return "\((withinSecond * scale).rounded(.down))"
    }
  }
}

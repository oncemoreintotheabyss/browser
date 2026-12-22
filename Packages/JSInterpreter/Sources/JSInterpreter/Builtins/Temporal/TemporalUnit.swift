/// A Temporal unit, largest first, so that `<` means larger.
///
/// Temporal section 13.1: <https://tc39.es/proposal-temporal/#sec-temporal-units>
enum TemporalUnit: Int, CaseIterable, Comparable {
  case year
  case month
  case week
  case day
  case hour
  case minute
  case second
  case millisecond
  case microsecond
  case nanosecond

  /// The singular name options take, as in "millisecond".
  var name: String { String(describing: self) }

  /// The unit a singular or plural option name stands for.
  init?(name: String) {
    let singular = name.hasSuffix("s") ? String(name.dropLast()) : name
    guard let unit = Self.allCases.first(where: { $0.name == singular }) else { return nil }
    self = unit
  }

  /// Whether the unit is a date unit: day or longer.
  var isDateUnit: Bool { self <= .day }

  /// The nanoseconds in one of the unit; a day counts as 24 hours.
  var nanoseconds: Int128 {
    switch self {
    case .year, .month, .week, .day: 86_400_000_000_000
    case .hour: 3_600_000_000_000
    case .minute: 60_000_000_000
    case .second: 1_000_000_000
    case .millisecond: 1_000_000
    case .microsecond: 1_000
    case .nanosecond: 1
    }
  }

  static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

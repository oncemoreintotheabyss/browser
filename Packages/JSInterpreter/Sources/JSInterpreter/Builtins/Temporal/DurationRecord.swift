/// A Duration Record: the ten fields of a Temporal.Duration, each an
/// integral Number, all of one sign.
///
/// Temporal section 7.5.1: <https://tc39.es/proposal-temporal/#sec-temporal-duration-records>
struct DurationRecord: Equatable {
  var years = 0.0
  var months = 0.0
  var weeks = 0.0
  var days = 0.0
  var hours = 0.0
  var minutes = 0.0
  var seconds = 0.0
  var milliseconds = 0.0
  var microseconds = 0.0
  var nanoseconds = 0.0

  /// The fields' names in the order the constructor takes them.
  static let fieldNames = [
    "years", "months", "weeks", "days", "hours", "minutes", "seconds", "milliseconds",
    "microseconds", "nanoseconds",
  ]

  /// The fields in the order the constructor takes them.
  var values: [Double] {
    get {
      [
        years, months, weeks, days, hours, minutes, seconds, milliseconds, microseconds,
        nanoseconds,
      ]
    }
    set {
      years = newValue[0]
      months = newValue[1]
      weeks = newValue[2]
      days = newValue[3]
      hours = newValue[4]
      minutes = newValue[5]
      seconds = newValue[6]
      milliseconds = newValue[7]
      microseconds = newValue[8]
      nanoseconds = newValue[9]
    }
  }

  init() {}

  init(values: [Double]) {
    self.values = values
  }

  /// DurationSign: -1, 0, or 1.
  ///
  /// Temporal section 7.5.11: <https://tc39.es/proposal-temporal/#sec-temporal-durationsign>
  var sign: Int {
    for value in values where value != 0 { return value < 0 ? -1 : 1 }
    return 0
  }

  /// CreateNegatedTemporalDuration's record: every field negated, with no
  /// negative zero.
  var negated: DurationRecord {
    DurationRecord(values: values.map { $0 == 0 ? 0 : -$0 })
  }

  /// The largest time duration IsValidDuration allows, exclusive: 2^53
  /// seconds, in nanoseconds.
  static let maximumTimeDuration = (Int128(1) << 53) * 1_000_000_000

  /// IsValidDuration: finite fields of one sign, years, months, and weeks
  /// below 2^32, and the rest less than 2^53 seconds altogether.
  ///
  /// Temporal section 7.5.12: <https://tc39.es/proposal-temporal/#sec-temporal-isvalidduration>
  var isValid: Bool {
    let fields = values
    if fields.contains(where: { !$0.isFinite }) { return false }
    if fields.contains(where: { $0 < 0 }) && fields.contains(where: { $0 > 0 }) { return false }
    let calendarLimit = 4_294_967_296.0
    if abs(years) >= calendarLimit || abs(months) >= calendarLimit || abs(weeks) >= calendarLimit {
      return false
    }
    guard let nanoseconds = dayAndTimeNanoseconds else { return false }
    return abs(nanoseconds) < Self.maximumTimeDuration
  }

  /// The days and time fields as nanoseconds, exactly, or nil when they
  /// are past what any valid duration holds. Days count as 24 hours.
  var dayAndTimeNanoseconds: Int128? {
    let units: [(Double, Int128)] = [
      (days, 86_400_000_000_000), (hours, 3_600_000_000_000), (minutes, 60_000_000_000),
      (seconds, 1_000_000_000), (milliseconds, 1_000_000), (microseconds, 1_000),
      (nanoseconds, 1),
    ]
    var total: Int128 = 0
    for (value, unit) in units {
      // Each field alone past the limit is enough to make the sum invalid.
      guard abs(value) < 1e25 / Double(unit), let exact = Int128(exactly: value) else {
        return nil
      }
      total += exact * unit
    }
    return total
  }
}

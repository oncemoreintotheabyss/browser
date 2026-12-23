/// The abstract operations of a wall-clock time.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-plaintime-abstract-ops>
extension TimeRecord {
  /// The fields' names, largest first, as PlainTime's constructor takes
  /// them.
  static let fieldNames = ["hour", "minute", "second", "millisecond", "microsecond", "nanosecond"]

  /// Each field's largest value.
  static let maximums = [23, 59, 59, 999, 999, 999]

  /// The fields, largest first.
  var values: [Int] {
    get { [hour, minute, second, millisecond, microsecond, nanosecond] }
    set {
      hour = newValue[0]
      minute = newValue[1]
      second = newValue[2]
      millisecond = newValue[3]
      microsecond = newValue[4]
      nanosecond = newValue[5]
    }
  }

  init(values: [Int]) {
    self.init()
    self.values = values
  }

  /// IsValidTime for fields that may be anything: each within its range.
  static func isValid(_ fields: [Double]) -> Bool {
    zip(fields, maximums).allSatisfy { $0 >= 0 && $0 <= Double($1) }
  }

  /// RegulateTime with overflow "constrain": each field clamped to its
  /// range.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-regulatetime>
  static func constrained(_ fields: [Double]) -> TimeRecord {
    TimeRecord(values: zip(fields, maximums).map { Int(min(max($0, 0), Double($1))) })
  }

  /// BalanceTime of a number of nanoseconds since midnight: the time of
  /// day, the whole days dropped.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-balancetime>
  init(wrapping nanoseconds: Int128) {
    let day = TemporalUnit.day.nanoseconds
    var remainder = nanoseconds % day
    if remainder < 0 { remainder += day }
    self.init()
    let units = TemporalUnit.allCases.filter { $0 >= .hour }
    for (index, unit) in units.enumerated() {
      values[index] = Int(remainder / unit.nanoseconds)
      remainder %= unit.nanoseconds
    }
  }

  /// TimeRecordToString: "HH:MM", then the seconds and fraction unless
  /// `showsSeconds` is false, with `digits` fractional digits, or as
  /// few as it needs when nil.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-timerecordtostring>
  func string(digits: Int?, showsSeconds: Bool = true) -> String {
    var text = JSRuntime.pad(Double(hour)) + ":" + JSRuntime.pad(Double(minute))
    guard showsSeconds else { return text }
    let fraction = nanosecondsSinceMidnight % TemporalUnit.second.nanoseconds
    text += ":" + JSRuntime.pad(Double(second))
    text += DurationRecord.fractionalSeconds(fraction, digits: digits)
    return text
  }
}

/// A Time Record: a wall-clock time of day, from hours to nanoseconds.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-time-records>
struct TimeRecord: Equatable {
  var hour = 0
  var minute = 0
  var second = 0
  var millisecond = 0
  var microsecond = 0
  var nanosecond = 0

  /// The time with its fraction of a second given in nanoseconds.
  init(hour: Int = 0, minute: Int = 0, second: Int = 0, fraction: Int = 0) {
    self.hour = hour
    self.minute = minute
    self.second = second
    millisecond = fraction / 1_000_000
    microsecond = fraction / 1_000 % 1_000
    nanosecond = fraction % 1_000
  }

  /// The nanoseconds since midnight.
  var nanosecondsSinceMidnight: Int128 {
    let seconds = Int128(hour) * 3_600 + Int128(minute) * 60 + Int128(second)
    let fraction = Int128(millisecond) * 1_000_000 + Int128(microsecond) * 1_000
    return seconds * 1_000_000_000 + fraction + Int128(nanosecond)
  }
}

/// A UTC offset as written in a string: its text, and its signed
/// nanoseconds.
struct UTCOffset: Equatable {
  var text: String
  var nanoseconds: Int128
}

/// The times and UTC offsets of the Temporal grammar.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-iso8601grammar>
extension ISOStringScanner {
  /// Time: an hour, then optionally minutes, then optionally seconds
  /// and a fraction, extended ("12:34:56.7") or basic ("123456.7")
  /// throughout. A leap second's 60 reads as 59.
  mutating func time() -> TimeRecord? {
    guard let hour = twoDigits(upTo: 23) else { return nil }
    return minutesAndSeconds(after: hour, allowsSeconds: true, maximumSecond: 60)
  }

  /// UTCOffset: a sign and an hour, then optionally minutes, and with
  /// `subMinutePrecision` optionally seconds and a fraction.
  mutating func utcOffset(subMinutePrecision: Bool) -> UTCOffset? {
    let start = position
    guard consume(anyOf: "+-") else { return nil }
    let isNegative = bytes[start] == UInt8(ascii: "-")
    guard
      let hour = twoDigits(upTo: 23),
      let time = minutesAndSeconds(
        after: hour, allowsSeconds: subMinutePrecision, maximumSecond: 59)
    else { return nil }
    let nanoseconds = time.nanosecondsSinceMidnight
    return UTCOffset(text: text(from: start), nanoseconds: isNegative ? -nanoseconds : nanoseconds)
  }

  /// What follows the hour of a TimeSpec or UTCOffset; the separators
  /// are all ":" or all absent.
  private mutating func minutesAndSeconds(
    after hour: Int, allowsSeconds: Bool, maximumSecond: Int
  ) -> TimeRecord? {
    let isExtended = consume(":")
    if !isExtended && !hasDigits(2) { return TimeRecord(hour: hour) }
    guard let minute = twoDigits(upTo: 59) else { return nil }
    let hasSeconds = isExtended ? peek() == UInt8(ascii: ":") : hasDigits(2)
    guard allowsSeconds, hasSeconds else { return TimeRecord(hour: hour, minute: minute) }
    if isExtended { position += 1 }
    guard let second = twoDigits(upTo: maximumSecond), let fraction = fraction() else {
      return nil
    }
    return TimeRecord(hour: hour, minute: minute, second: min(second, 59), fraction: fraction)
  }
}

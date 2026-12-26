/// What a Temporal.ZonedDateTime holds: an exact time, a time zone, and a
/// calendar.
struct ZonedDateTime: Equatable {
  var epochNanoseconds: Int128
  var timeZone: TemporalTimeZone
  var calendar = "iso8601"

  /// The zone's UTC offset at the exact time.
  var offsetNanoseconds: Int128 { timeZone.offsetNanoseconds(at: epochNanoseconds) }

  /// GetISODateTimeFor: the wall-clock date and time.
  var dateTime: ISODateTime { timeZone.dateTime(at: epochNanoseconds) }
}

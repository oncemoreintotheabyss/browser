/// What a Temporal.ZonedDateTime holds: an exact time and a time zone.
/// Its calendar is always "iso8601".
struct ZonedDateTime: Equatable {
  var epochNanoseconds: Int128
  var timeZone: TemporalTimeZone

  /// The zone's UTC offset at the exact time.
  var offsetNanoseconds: Int128 { timeZone.offsetNanoseconds(at: epochNanoseconds) }

  /// GetISODateTimeFor: the wall-clock date and time.
  var dateTime: ISODateTime { timeZone.dateTime(at: epochNanoseconds) }
}

import Intl
import JSHeap

/// Temporal's `toLocaleString` methods, through a new Intl.DateTimeFormat
/// (ECMA-402 with Temporal, section 15.12).
extension JSRuntime {
  /// A Temporal object formatted by a DateTimeFormat made from the call's
  /// locales and options, with the components the type needs and its
  /// defaults.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sup-temporal.plaindate.prototype.tolocalestring>
  mutating func temporalLocaleString(
    _ value: JSValue, _ call: HostCall, required: DateTimeFormatNeed, defaults: DateTimeFormatNeed
  ) throws(JSThrow) -> JSValue {
    let record = try createDateTimeFormat(
      locales: argument(call, 0), options: argument(call, 1), required: required,
      defaults: defaults)
    guard let formattable = try temporalFormattable(value, calendar: record.options.calendar)
    else { return .undefined }
    let parts = try formatTemporal(record, formattable)
    return .string(heap.makeString(parts.map(\.value).joined()))
  }

  /// Temporal.ZonedDateTime.prototype.toLocaleString: the exact time
  /// formatted in the ZonedDateTime's own time zone, which the options may
  /// not name, with the time zone's short name when the options choose no
  /// style and no component.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sup-temporal.zoneddatetime.prototype.tolocalestring>
  mutating func zonedLocaleString(_ zoned: ZonedDateTime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    var record = try createDateTimeFormat(
      locales: argument(call, 0), options: argument(call, 1), required: .any, defaults: .all,
      toLocaleStringTimeZone: zoned.timeZone.identifier)
    let hasStyle = record.options.dateStyle != nil || record.options.timeStyle != nil
    if !hasStyle, record.requested.isEmpty {
      record.requested.timeZoneName = "short"
    }
    let instant = TemporalFormattable(kind: .instant, milliseconds: zoned.epochNanoseconds)
    let parts = try formatTemporal(record, instant)
    return .string(heap.makeString(parts.map(\.value).joined()))
  }
}

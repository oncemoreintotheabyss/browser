import JSHeap

/// Annex B's `getYear` and `setYear` of Date.prototype, years counted from
/// 1900.
extension JSRuntime {
  mutating func installDateAnnexB(_ prototype: JSObject, _ context: RealmContext) {
    defineMethod(
      prototype, "getYear", 0, context,
      Self.dateGetter("Year", local: true) { TimeValue.yearFromTime($0) - 1900 })
    defineMethod(prototype, "setYear", 1, context, Self.dateSetYear)
  }

  /// Date.prototype.setYear ( year ): years 0 to 99 are 1900 to 1999.
  ///
  /// ECMA-262 section B.2.3.2: <https://tc39.es/ecma262/#sec-date.prototype.setyear>
  static func dateSetYear(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let time = try runtime.thisTimeValue(call.this, "Date.prototype.setYear")
    let year = try runtime.toNumber(runtime.argument(call, 0))
    var fields = Self.dateFields(time.isNaN ? 0 : runtime.localTime(time))
    fields[DateField.year.rawValue] = TimeValue.makeFullYear(year)
    let clipped = TimeValue.timeClip(runtime.utc(TimeValue.makeDate(fields: fields)))
    runtime.setTimeValue(of: call.this, clipped)
    return .number(clipped)
  }
}

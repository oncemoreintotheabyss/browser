import JSHeap

/// The getters of Date.prototype (ECMA-262 section 21.4.4), in local time
/// and in UTC.
extension JSRuntime {
  mutating func installDateGetters(_ prototype: JSObject, _ context: RealmContext) {
    for (name, component) in Self.dateComponents {
      defineMethod(
        prototype, "get\(name)", 0, context, Self.dateGetter(name, local: true, component))
      defineMethod(
        prototype, "getUTC\(name)", 0, context, Self.dateGetter(name, local: false, component))
    }
    defineMethod(prototype, "getTime", 0, context, Self.dateGetter("Time", local: false) { $0 })
    defineMethod(prototype, "getTimezoneOffset", 0, context, Self.dateGetTimezoneOffset)
    defineMethod(prototype, "valueOf", 0, context, Self.dateGetter("valueOf", local: false) { $0 })
  }

  /// The parts of a time value that have a getter in local time and one in
  /// UTC, by the name they share: `getDate` and `getUTCDate`.
  static let dateComponents: [(String, @Sendable (Double) -> Double)] = [
    ("Date", TimeValue.dateFromTime),
    ("Day", TimeValue.weekDay),
    ("FullYear", TimeValue.yearFromTime),
    ("Hours", TimeValue.hourFromTime),
    ("Milliseconds", TimeValue.millisecondFromTime),
    ("Minutes", TimeValue.minuteFromTime),
    ("Month", TimeValue.monthFromTime),
    ("Seconds", TimeValue.secondFromTime),
  ]

  /// A getter: thisTimeValue, NaN for an invalid date, else `component` of
  /// the time value, in local time if `local`.
  ///
  /// ECMA-262 section 21.4.4.2: <https://tc39.es/ecma262/#sec-date.prototype.getdate>
  static func dateGetter(
    _ name: String,
    local: Bool,
    _ component: @escaping (Double) -> Double
  ) -> HostFunction {
    { (runtime: inout JSRuntime, call: HostCall) throws(JSThrow) -> JSValue in
      let time = try runtime.thisTimeValue(call.this, "Date.prototype.get\(name)")
      guard !time.isNaN else { return .number(.nan) }
      return .number(component(local ? runtime.localTime(time) : time))
    }
  }

  /// Date.prototype.getTimezoneOffset ( ): minutes from local time to UTC.
  ///
  /// ECMA-262 section 21.4.4.11: <https://tc39.es/ecma262/#sec-date.prototype.gettimezoneoffset>
  static func dateGetTimezoneOffset(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let time = try runtime.thisTimeValue(call.this, "Date.prototype.getTimezoneOffset")
    guard !time.isNaN else { return .number(.nan) }
    return .number((time - runtime.localTime(time)) / TimeValue.msPerMinute)
  }
}

import JSHeap

/// Date.prototype's `toLocaleString`, `toLocaleDateString`, and
/// `toLocaleTimeString`, through a new Intl.DateTimeFormat (ECMA-402
/// section 21.4).
extension JSRuntime {
  mutating func installDateLocaleMethods(_ prototype: JSObject, _ context: RealmContext) {
    defineMethod(
      prototype, "toLocaleDateString", 0, context,
      Self.dateLocaleMethod("toLocaleDateString", required: .date, defaults: .date))
    defineMethod(
      prototype, "toLocaleString", 0, context,
      Self.dateLocaleMethod("toLocaleString", required: .any, defaults: .all))
    defineMethod(
      prototype, "toLocaleTimeString", 0, context,
      Self.dateLocaleMethod("toLocaleTimeString", required: .time, defaults: .time))
  }

  /// A method that formats this time value with a DateTimeFormat made from
  /// its locales and options, `Invalid Date` for NaN.
  ///
  /// ECMA-402 section 21.4.1: <https://tc39.es/ecma402/#sup-date.prototype.tolocalestring>
  static func dateLocaleMethod(
    _ name: String, required: DateTimeFormatNeed, defaults: DateTimeFormatNeed
  ) -> HostFunction {
    { (runtime: inout JSRuntime, call: HostCall) throws(JSThrow) -> JSValue in
      let time = try runtime.thisTimeValue(call.this, "Date.prototype.\(name)")
      if time.isNaN { return .string(runtime.heap.makeString("Invalid Date")) }
      let record = try runtime.createDateTimeFormat(
        locales: runtime.argument(call, 0), options: runtime.argument(call, 1),
        required: required, defaults: defaults)
      let parts = try runtime.formatTimeValue(record, time)
      return .string(runtime.heap.makeString(parts.map(\.value).joined()))
    }
  }
}

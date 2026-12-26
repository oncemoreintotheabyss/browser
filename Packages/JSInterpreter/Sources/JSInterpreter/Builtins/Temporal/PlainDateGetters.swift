import JSHeap

/// The calendar's accessors of PlainDate and PlainDateTime, and the
/// time's of PlainDateTime.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-properties-of-the-temporal-plaindate-prototype-object>
extension JSRuntime {
  /// How an accessor finds its receiver's date: by the receiver and the
  /// accessor's name, for the error message.
  typealias DateReader = (inout JSRuntime, HostCall, String) throws(JSThrow) -> ISODate

  mutating func installPlainDateGetters(_ context: RealmContext, on prototype: JSObject) {
    installCalendarGetters(context, on: prototype) { runtime, call, name throws(JSThrow) in
      try runtime.thisPlainDate(call, name)
    }
  }

  mutating func installPlainDateTimeGetters(_ context: RealmContext, on prototype: JSObject) {
    installCalendarGetters(context, on: prototype) { runtime, call, name throws(JSThrow) in
      try runtime.thisPlainDateTime(call, name).date
    }
    for (index, name) in TimeRecord.fieldNames.enumerated() {
      defineGetter(prototype, key: heap.propertyKey(name), name: name, context) {
        runtime, call throws(JSThrow) in
        .number(Double(try runtime.thisPlainDateTime(call, name).time.values[index]))
      }
    }
  }

  /// The accessors CalendarISOToDate's fields back, or of them only
  /// those named in `names`.
  mutating func installCalendarGetters(
    _ context: RealmContext, on prototype: JSObject, only names: Set<String>? = nil,
    _ read: @escaping DateReader
  ) {
    let numbers: [(String, (CalendarDateRecord) -> Int?)] = [
      ("day", \.day), ("dayOfWeek", \.dayOfWeek), ("dayOfYear", \.dayOfYear),
      ("daysInMonth", \.daysInMonth), ("daysInWeek", { _ in 7 }), ("daysInYear", \.daysInYear),
      ("eraYear", \.eraYear), ("month", \.month), ("monthsInYear", \.monthsInYear),
      ("weekOfYear", \.weekOfYear), ("year", \.year), ("yearOfWeek", \.yearOfWeek),
    ]
    for (name, field) in numbers where names?.contains(name) != false {
      defineGetter(prototype, key: heap.propertyKey(name), name: name, context) {
        runtime, call throws(JSThrow) in
        let date = try read(&runtime, call, name).calendarDate(runtime.calendarID(of: call.this))
        return field(date).map { .number(Double($0)) } ?? .undefined
      }
    }
    let others: [(String, (inout JSRuntime, CalendarDateRecord) -> JSValue)] = [
      ("era", { runtime, date in date.era.map { runtime.stringValue($0.utf16) } ?? .undefined }),
      ("inLeapYear", { _, date in .boolean(date.inLeapYear) }),
      ("monthCode", { runtime, date in runtime.stringValue(date.monthCode.utf16) }),
    ]
    for (name, value) in others where names?.contains(name) != false {
      defineGetter(prototype, key: heap.propertyKey(name), name: name, context) {
        runtime, call throws(JSThrow) in
        let date = try read(&runtime, call, name).calendarDate(runtime.calendarID(of: call.this))
        return value(&runtime, date)
      }
    }
    if names?.contains("calendarId") != false {
      defineGetter(prototype, key: heap.propertyKey("calendarId"), name: "calendarId", context) {
        runtime, call throws(JSThrow) in
        _ = try read(&runtime, call, "calendarId")
        return runtime.stringValue(runtime.calendarID(of: call.this).utf16)
      }
    }
  }
}

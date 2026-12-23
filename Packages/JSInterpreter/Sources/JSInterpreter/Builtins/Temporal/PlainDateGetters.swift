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
    let numbers: [(String, (ISODate) -> Int)] = [
      ("day", \.day), ("dayOfWeek", \.dayOfWeek), ("dayOfYear", \.dayOfYear),
      ("daysInMonth", \.daysInMonth), ("daysInWeek", { _ in 7 }), ("daysInYear", \.daysInYear),
      ("month", \.month), ("monthsInYear", { _ in 12 }), ("weekOfYear", { $0.isoWeek.week }),
      ("year", \.year), ("yearOfWeek", { $0.isoWeek.year }),
    ]
    for (name, field) in numbers where names?.contains(name) != false {
      defineGetter(prototype, key: heap.propertyKey(name), name: name, context) {
        runtime, call throws(JSThrow) in
        .number(Double(field(try read(&runtime, call, name))))
      }
    }
    let others: [(String, (inout JSRuntime, ISODate) -> JSValue)] = [
      ("calendarId", { runtime, _ in runtime.stringValue("iso8601".utf16) }),
      ("era", { _, _ in .undefined }), ("eraYear", { _, _ in .undefined }),
      ("inLeapYear", { _, date in .boolean(ISODate.isLeapYear(date.year)) }),
      ("monthCode", { runtime, date in runtime.stringValue(date.monthCode.utf16) }),
    ]
    for (name, value) in others where names?.contains(name) != false {
      defineGetter(prototype, key: heap.propertyKey(name), name: name, context) {
        runtime, call throws(JSThrow) in
        value(&runtime, try read(&runtime, call, name))
      }
    }
  }
}

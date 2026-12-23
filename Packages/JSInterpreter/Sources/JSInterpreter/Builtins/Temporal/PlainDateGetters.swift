import JSHeap

/// Temporal.PlainDate.prototype's accessors, the calendar's view of the
/// date.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-properties-of-the-temporal-plaindate-prototype-object>
extension JSRuntime {
  mutating func installPlainDateGetters(_ context: RealmContext, on prototype: JSObject) {
    let numbers: [(String, (ISODate) -> Int)] = [
      ("day", \.day), ("dayOfWeek", \.dayOfWeek), ("dayOfYear", \.dayOfYear),
      ("daysInMonth", \.daysInMonth), ("daysInWeek", { _ in 7 }), ("daysInYear", \.daysInYear),
      ("month", \.month), ("monthsInYear", { _ in 12 }), ("weekOfYear", { $0.isoWeek.week }),
      ("year", \.year), ("yearOfWeek", { $0.isoWeek.year }),
    ]
    for (name, field) in numbers {
      definePlainDateGetter(name, context, on: prototype) { _, date in
        .number(Double(field(date)))
      }
    }
    definePlainDateGetter("calendarId", context, on: prototype) { runtime, _ in
      runtime.stringValue("iso8601".utf16)
    }
    definePlainDateGetter("era", context, on: prototype) { _, _ in .undefined }
    definePlainDateGetter("eraYear", context, on: prototype) { _, _ in .undefined }
    definePlainDateGetter("inLeapYear", context, on: prototype) { _, date in
      .boolean(ISODate.isLeapYear(date.year))
    }
    definePlainDateGetter("monthCode", context, on: prototype) { runtime, date in
      runtime.stringValue(date.monthCode.utf16)
    }
  }

  /// An accessor reading the receiver's date.
  private mutating func definePlainDateGetter(
    _ name: String, _ context: RealmContext, on prototype: JSObject,
    _ value: @escaping (inout JSRuntime, ISODate) -> JSValue
  ) {
    defineGetter(prototype, key: heap.propertyKey(name), name: name, context) {
      runtime, call throws(JSThrow) in
      value(&runtime, try runtime.thisPlainDate(call, name))
    }
  }
}

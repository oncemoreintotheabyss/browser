import JSHeap

/// The setters of Date.prototype (ECMA-262 section 21.4.4), in local time
/// and in UTC.
extension JSRuntime {
  /// A setter's arguments replace consecutive fields of the date, from
  /// `first` to the end of its date or its time: `setHours(h, m, s, ms)`
  /// starts at `.hour` and takes four.
  enum DateField: Int {
    case year
    case month
    case date
    case hour
    case minute
    case second
    case millisecond

    /// How many arguments a setter starting at this field takes.
    var setterArgumentCount: Int {
      (self <= .date ? Self.date.rawValue : Self.millisecond.rawValue) + 1 - rawValue
    }

    static func <= (left: Self, right: Self) -> Bool { left.rawValue <= right.rawValue }
  }

  /// The setters with a local and a UTC form, by the name they share, and
  /// the first field each sets.
  static let dateSetters: [(String, DateField)] = [
    ("Date", .date),
    ("FullYear", .year),
    ("Hours", .hour),
    ("Milliseconds", .millisecond),
    ("Minutes", .minute),
    ("Month", .month),
    ("Seconds", .second),
  ]

  mutating func installDateSetters(_ prototype: JSObject, _ context: RealmContext) {
    for (name, first) in Self.dateSetters {
      let count = first.setterArgumentCount
      defineMethod(
        prototype, "set\(name)", count, context, Self.dateSetter(name, first, local: true))
      defineMethod(
        prototype, "setUTC\(name)", count, context, Self.dateSetter(name, first, local: false))
    }
    defineMethod(prototype, "setTime", 1, context, Self.dateSetTime)
  }

  /// A setter. It reads the time value first, then ToNumber on each
  /// argument it takes; an invalid date stays invalid, except that
  /// `setFullYear` starts from +0. The fields it does not set keep their
  /// values, and the result goes through MakeDay, MakeTime, MakeDate, UTC
  /// for a local setter, and TimeClip.
  ///
  /// ECMA-262 section 21.4.4.20: <https://tc39.es/ecma262/#sec-date.prototype.setdate>
  static func dateSetter(
    _ name: String,
    _ first: DateField,
    local: Bool
  ) -> HostFunction {
    let method = "Date.prototype.set\(local ? "" : "UTC")\(name)"
    return { (runtime: inout JSRuntime, call: HostCall) throws(JSThrow) -> JSValue in
      var time = try runtime.thisTimeValue(call.this, method)
      var arguments: [Double] = []
      for index in 0..<min(max(call.argumentCount, 1), first.setterArgumentCount) {
        arguments.append(try runtime.toNumber(runtime.argument(call, index)))
      }
      if time.isNaN {
        guard first == .year else { return .number(.nan) }
        time = 0
      } else if local {
        time = runtime.localTime(time)
      }
      var fields = Self.dateFields(time)
      for (offset, value) in arguments.enumerated() { fields[first.rawValue + offset] = value }
      let newTime = TimeValue.makeDate(fields: fields)
      let clipped = TimeValue.timeClip(local ? runtime.utc(newTime) : newTime)
      runtime.setTimeValue(of: call.this, clipped)
      return .number(clipped)
    }
  }

  /// Date.prototype.setTime ( time ).
  ///
  /// ECMA-262 section 21.4.4.27: <https://tc39.es/ecma262/#sec-date.prototype.settime>
  static func dateSetTime(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    _ = try runtime.thisTimeValue(call.this, "Date.prototype.setTime")
    let time = TimeValue.timeClip(try runtime.toNumber(runtime.argument(call, 0)))
    runtime.setTimeValue(of: call.this, time)
    return .number(time)
  }

  /// The year, month, date, hours, minutes, seconds, and milliseconds of a
  /// time value.
  static func dateFields(_ time: Double) -> [Double] {
    [
      TimeValue.yearFromTime(time), TimeValue.monthFromTime(time), TimeValue.dateFromTime(time),
      TimeValue.hourFromTime(time), TimeValue.minuteFromTime(time),
      TimeValue.secondFromTime(time), TimeValue.millisecondFromTime(time),
    ]
  }

  /// Sets the [[DateValue]] of a Date object.
  mutating func setTimeValue(of date: JSValue, _ time: Double) {
    guard let object = date.object else { return }
    heap.setInternalSlots(
      InternalSlots(kind: InternalSlotKind.dateValue.rawValue, values: [.number(time)]), of: object)
  }
}

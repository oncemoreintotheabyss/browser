import Foundation
import JSHeap

/// The Date constructor and its functions (ECMA-262 sections 21.4.2 and
/// 21.4.3).
extension JSRuntime {
  mutating func installDateBuiltins(_ context: inout RealmContext) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    context.realm.intrinsics[.datePrototype] = prototype
    let constructor = defineConstructor(
      "Date", 7, prototype: prototype, context, Self.dateConstructor)
    defineMethod(constructor, "UTC", 7, context, Self.dateUTC)
    defineMethod(constructor, "now", 0, context, Self.dateNow)
    defineMethod(constructor, "parse", 1, context, Self.dateParse)
    installDatePrototype(prototype, context)
    installDateGetters(prototype, context)
    installDateSetters(prototype, context)
    installDateAnnexB(prototype, context)
  }

  /// Date ( ...values ).
  ///
  /// ECMA-262 section 21.4.2.1: <https://tc39.es/ecma262/#sec-date>
  static func dateConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    if call.newTarget.isUndefined {
      return .string(runtime.heap.makeString(runtime.dateString(currentTime())))
    }
    let time: Double
    switch call.argumentCount {
    case 0: time = currentTime()
    case 1: time = try runtime.timeValue(from: runtime.argument(call, 0))
    default: time = try runtime.utc(runtime.timeFromComponents(call))
    }
    let prototype = try runtime.prototype(from: call.newTarget) { $0[.datePrototype] }
    let date = runtime.makeObject(
      prototype: prototype, slots: .dateValue, values: [.number(TimeValue.timeClip(time))])
    return .object(date)
  }

  /// The time value of `new Date(value)`: another Date's, a parsed string,
  /// or a number.
  private mutating func timeValue(from value: JSValue) throws(JSThrow) -> Double {
    if let time = slotValue(of: value, .dateValue)?.number { return time }
    let primitive = try toPrimitive(value)
    if let string = primitive.string { return parseDate(heap.repairedSwiftString(of: string)) }
    return try toNumber(primitive)
  }

  /// MakeDate of the year, month, date, hours, minutes, seconds, and
  /// milliseconds in a call's arguments, as `new Date` and `Date.UTC` read
  /// them: ToNumber on each in order, the year through MakeFullYear.
  mutating func timeFromComponents(_ call: HostCall) throws(JSThrow) -> Double {
    var components: [Double] = [.nan, 0, 1, 0, 0, 0, 0]
    for index in 0..<min(max(call.argumentCount, 1), components.count) {
      components[index] = try toNumber(argument(call, index))
    }
    components[0] = TimeValue.makeFullYear(components[0])
    return TimeValue.makeDate(fields: components)
  }

  /// Date.now ( ).
  ///
  /// ECMA-262 section 21.4.3.1: <https://tc39.es/ecma262/#sec-date.now>
  static func dateNow(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    .number(currentTime())
  }

  /// Date.parse ( string ).
  ///
  /// ECMA-262 section 21.4.3.2: <https://tc39.es/ecma262/#sec-date.parse>
  static func dateParse(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let string = try runtime.toString(runtime.argument(call, 0))
    return .number(runtime.parseDate(runtime.heap.repairedSwiftString(of: string)))
  }

  /// Date.UTC ( year [ , month [ , date [ , hours [ , minutes [ , seconds
  /// [ , ms ] ] ] ] ] ] ).
  ///
  /// ECMA-262 section 21.4.3.4: <https://tc39.es/ecma262/#sec-date.utc>
  static func dateUTC(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    .number(TimeValue.timeClip(try runtime.timeFromComponents(call)))
  }

  /// The current time value: milliseconds since the epoch, whole.
  static func currentTime() -> Double {
    (Date().timeIntervalSince1970 * TimeValue.msPerSecond).rounded(.down)
  }

  /// thisTimeValue: the [[DateValue]] of `value`, or a TypeError.
  mutating func thisTimeValue(_ value: JSValue, _ method: String) throws(JSThrow) -> Double {
    if let time = slotValue(of: value, .dateValue)?.number { return time }
    throw makeError(.typeError, "\(method) requires that 'this' be a Date")
  }
}

import Foundation
import JSHeap

/// Temporal.Now: the current exact time and the system time zone.
///
/// Temporal section 2: <https://tc39.es/proposal-temporal/#sec-temporal-now-object>
extension JSRuntime {
  mutating func installNowBuiltins(_ context: inout RealmContext, on temporal: JSObject) {
    let now = heap.makeObject(prototype: context.realm.objectPrototype)
    defineBuiltinProperty(temporal, heap.propertyKey("Now"), .object(now))
    defineMethod(now, "instant", 0, context, Self.nowInstant)
    defineMethod(now, "timeZoneId", 0, context, Self.nowTimeZoneId)
    installNowPlainBuiltins(context, on: now)
    defineToStringTag(now, "Temporal.Now")
  }

  /// Temporal.Now.instant ( ).
  ///
  /// Temporal section 2.2.1: <https://tc39.es/proposal-temporal/#sec-temporal.now.instant>
  static func nowInstant(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    .object(try runtime.makeInstant(Self.systemEpochNanoseconds()))
  }

  /// Temporal.Now.timeZoneId ( ).
  ///
  /// Temporal section 2.2.2: <https://tc39.es/proposal-temporal/#sec-temporal.now.timezoneid>
  static func nowTimeZoneId(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    runtime.stringValue(runtime.timeZone.identifier.utf16)
  }

  /// SystemUTCEpochNanoseconds: the current time, to the nanosecond the
  /// system clock gives.
  ///
  /// Temporal section 2.3.2: <https://tc39.es/proposal-temporal/#sec-temporal-systemutcepochnanoseconds>
  static func systemEpochNanoseconds() -> Int128 {
    var time = timespec()
    clock_gettime(CLOCK_REALTIME, &time)
    return Int128(time.tv_sec) * 1_000_000_000 + Int128(time.tv_nsec)
  }
}

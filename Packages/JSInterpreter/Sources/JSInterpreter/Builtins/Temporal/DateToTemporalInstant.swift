import JSHeap

/// Date.prototype.toTemporalInstant, which Temporal adds to Date.
extension JSRuntime {
  mutating func installDateToTemporalInstant(_ context: inout RealmContext) {
    let prototype = context.realm[.datePrototype]
    defineMethod(prototype, "toTemporalInstant", 0, context, Self.dateToTemporalInstant)
  }

  /// Date.prototype.toTemporalInstant ( ).
  ///
  /// Temporal section 15.1.1: <https://tc39.es/proposal-temporal/#sec-date.prototype.totemporalinstant>
  static func dateToTemporalInstant(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let time = try runtime.thisTimeValue(call.this, "Date.prototype.toTemporalInstant")
    guard time.isFinite else { throw runtime.makeError(.rangeError, "Invalid Date") }
    return .object(try runtime.makeInstant(Int128(time) * 1_000_000))
  }
}

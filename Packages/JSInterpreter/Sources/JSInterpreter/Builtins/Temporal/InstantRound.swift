import JSHeap

/// Temporal.Instant.prototype.round.
extension JSRuntime {
  /// Temporal.Instant.prototype.round ( roundTo ).
  ///
  /// Temporal section 8.3.9: <https://tc39.es/proposal-temporal/#sec-temporal.instant.prototype.round>
  static func instantRound(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let nanoseconds = try runtime.thisInstant(call, "round")
    let options = try runtime.unitOptions(runtime.argument(call, 0), shorthand: "smallestUnit")
    let increment = try runtime.roundingIncrement(options)
    let mode = try runtime.roundingMode(options, fallback: .halfExpand)
    guard let smallest = try runtime.unitOption(options, "smallestUnit")?.unit,
      !smallest.isDateUnit
    else {
      throw runtime.makeError(.rangeError, "round needs a smallestUnit of hours or smaller")
    }
    // The increment must divide a solar day evenly.
    let unitsPerDay = TemporalUnit.day.nanoseconds / smallest.nanoseconds
    guard increment <= unitsPerDay, unitsPerDay % increment == 0 else {
      throw runtime.makeError(.rangeError, "\(increment) does not divide a day evenly")
    }
    let rounded = mode.roundAsIfPositive(
      nanoseconds, toIncrement: increment * smallest.nanoseconds)
    return .object(try runtime.makeInstant(rounded))
  }
}

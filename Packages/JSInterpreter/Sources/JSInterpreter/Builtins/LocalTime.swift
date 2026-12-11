import Foundation

/// Local time: LocalTime and UTC of ECMA-262 section 21.4.1, through the
/// runtime's `timeZone`.
extension JSRuntime {
  /// The local time zone's offset from UTC at the instant `time`, in
  /// milliseconds.
  ///
  /// ECMA-262 section 21.4.1.20: <https://tc39.es/ecma262/#sec-getnamedtimezoneoffsetnanoseconds>
  func offset(atUTC time: Double) -> Double {
    let date = Date(timeIntervalSince1970: time / TimeValue.msPerSecond)
    return Double(timeZone.secondsFromGMT(for: date)) * TimeValue.msPerSecond
  }

  /// LocalTime ( t ).
  ///
  /// ECMA-262 section 21.4.1.25: <https://tc39.es/ecma262/#sec-localtime>
  func localTime(_ time: Double) -> Double {
    time + offset(atUTC: time)
  }

  /// UTC ( t ): the instant a local time names. A local time that happens
  /// twice is the earlier instant; one skipped by a transition takes the
  /// offset from before it.
  ///
  /// ECMA-262 section 21.4.1.26: <https://tc39.es/ecma262/#sec-utc-t>
  func utc(_ time: Double) -> Double {
    guard time.isFinite else { return .nan }
    // A transition moves the offset by hours, so the offsets a day either
    // side are the candidates.
    let before = offset(atUTC: time - TimeValue.msPerDay)
    let after = offset(atUTC: time + TimeValue.msPerDay)
    let instants = [time - before, time - after].filter { localTime($0) == time }
    return instants.min() ?? time - before
  }
}

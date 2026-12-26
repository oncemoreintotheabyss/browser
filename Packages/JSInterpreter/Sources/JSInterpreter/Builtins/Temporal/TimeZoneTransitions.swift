import Foundation

/// GetNamedTimeZoneNextTransition and GetNamedTimeZonePreviousTransition:
/// the exact times at which a named zone's offset changes. The candidates
/// are the transitions its TZif data lists and, past the last of them,
/// Foundation's daylight saving time transitions by the zone's rules;
/// each counts only where `offsetNanoseconds(at:)` changes there.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-getnamedtimezonenexttransition>
extension TemporalTimeZone {
  /// The first offset change after `start`, or nil: none for UTC and
  /// offset zones, and none past Temporal's limits.
  func nextTransition(after start: Int128) -> Int128? {
    guard case .named(let name) = self, name != "UTC" else { return nil }
    let listed = TZifTransitions(zoneNamed: name).times.map(Self.nanoseconds)
    if let found = listed.first(where: { $0 > start && changesOffset(at: $0) }) {
      return EpochNanoseconds.isValid(found) ? found : nil
    }
    var from = max(start, listed.last ?? start)
    for _ in 0..<4 {
      guard let next = daylightSavingTimeTransition(name, after: from), next > from,
        EpochNanoseconds.isValid(next)
      else { return nil }
      if next > start, changesOffset(at: next) { return next }
      from = next
    }
    return nil
  }

  /// The last offset change before `end`, or nil: none for UTC and
  /// offset zones, and none past Temporal's limits.
  func previousTransition(before end: Int128) -> Int128? {
    guard case .named(let name) = self, name != "UTC" else { return nil }
    let listed = TZifTransitions(zoneNamed: name).times.map(Self.nanoseconds)
    if let ruled = ruledTransition(name, before: end, after: listed.last) { return ruled }
    let found = listed.last { $0 < end && changesOffset(at: $0) }
    return found.flatMap { EpochNanoseconds.isValid($0) ? $0 : nil }
  }

  /// The last daylight saving time transition by the zone's rules before
  /// `end` and after the last listed one: a zone with rules has one
  /// within any 400 days.
  private func ruledTransition(_ name: String, before end: Int128, after lastListed: Int128?)
    -> Int128?
  {
    let window = end - 400 * TemporalUnit.day.nanoseconds
    var from = max(window, lastListed ?? window)
    var found: Int128?
    while from < end {
      guard let next = daylightSavingTimeTransition(name, after: from), next > from, next < end
      else { break }
      if changesOffset(at: next) { found = next }
      from = next
    }
    return found.flatMap { EpochNanoseconds.isValid($0) ? $0 : nil }
  }

  private func changesOffset(at epochNanoseconds: Int128) -> Bool {
    offsetNanoseconds(at: epochNanoseconds) != offsetNanoseconds(at: epochNanoseconds - 1)
  }

  private func daylightSavingTimeTransition(_ name: String, after epochNanoseconds: Int128)
    -> Int128?
  {
    guard let zone = TimeZone(identifier: name) else { return nil }
    let seconds = Double(JSRuntime.floorDivide(epochNanoseconds, TemporalUnit.second.nanoseconds))
    guard
      let date = zone.nextDaylightSavingTimeTransition(after: Date(timeIntervalSince1970: seconds))
    else { return nil }
    return Int128(date.timeIntervalSince1970.rounded()) * TemporalUnit.second.nanoseconds
  }

  private static func nanoseconds(_ seconds: Int64) -> Int128 {
    Int128(seconds) * TemporalUnit.second.nanoseconds
  }
}

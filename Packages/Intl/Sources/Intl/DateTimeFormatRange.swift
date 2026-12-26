import Foundation

extension DateTimeFormat {
  /// PartitionDateTimeRangePattern ( dateTimeFormat, x, y ) for two time
  /// values already clipped: the range pattern for the largest field the
  /// two differ in, or the one date where they differ in no field the
  /// pattern shows. Fields smaller than the smallest shown are not
  /// compared, as ICU does, where ECMA-402 compares the milliseconds of a
  /// pattern without them.
  ///
  /// ECMA-402 section 11.5.8: <https://tc39.es/ecma402/#sec-partitiondatetimerangepattern>
  public func rangeParts(fromEpochMilliseconds start: Double, to end: Double)
    -> [DateTimeRangePart]
  {
    let formatter = makeFormatter()
    let startDate = Date(timeIntervalSince1970: start / 1000)
    let endDate = Date(timeIntervalSince1970: end / 1000)
    let patterns = DateTimeRangePatterns(pattern: parsedPattern, locale: options.locale)
    let digits = resolvedComponents.fractionalSecondDigits ?? 3
    var selected: DateTimeRangePattern?
    var fieldsEqual = true
    var checkMoreFields = true
    for field in DateTimeRangeField.allCases {
      if let smallest = patterns.smallestShown, field > smallest { break }
      let rangePattern = patterns.byField[field]
      if selected != nil && rangePattern == nil { checkMoreFields = false }
      guard fieldsEqual && checkMoreFields else { continue }
      selected = rangePattern
      let first = field.value(at: startDate, formatter: formatter, fractionalDigits: digits)
      let second = field.value(at: endDate, formatter: formatter, fractionalDigits: digits)
      if first != second { fieldsEqual = false }
    }
    if fieldsEqual {
      return parts(of: parsedPattern.pieces, at: startDate, formatter: formatter).map {
        DateTimeRangePart(type: $0.type, value: $0.value, source: .shared)
      }
    }
    return (selected ?? patterns.fallback).parts.flatMap { part in
      let date = part.source == .endRange ? endDate : startDate
      return parts(of: part.pieces, at: date, formatter: formatter).map {
        DateTimeRangePart(type: $0.type, value: $0.value, source: part.source)
      }
    }
  }
}

/// One piece of a formatted range of dates, as Intl.DateTimeFormat's
/// `formatRangeToParts` gives it.
public struct DateTimeRangePart: Hashable, Sendable {
  public let type: DateTimeFormatPartType
  public let value: String
  public let source: RangeSource

  public init(type: DateTimeFormatPartType, value: String, source: RangeSource) {
    self.type = type
    self.value = value
    self.source = source
  }
}

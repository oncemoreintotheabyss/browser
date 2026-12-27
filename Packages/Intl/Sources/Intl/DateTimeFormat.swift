import Foundation

/// Intl.DateTimeFormat's pattern and formatting: the locale's pattern for
/// the components or styles, which Foundation's date formats choose, and
/// each of its fields written by Foundation in the locale, calendar,
/// numbering system, and time zone.
public struct DateTimeFormat: Sendable {
  public let options: DateTimeFormatOptions
  /// The pattern chosen, in UTS 35's syntax.
  public let pattern: String
  let parsedPattern: DateTimePattern

  public init(_ options: DateTimeFormatOptions) {
    self.options = options
    let pattern = Self.pattern(for: options)
    self.pattern = pattern
    parsedPattern = DateTimePattern(parsing: pattern)
  }

  /// The components the pattern shows, which `resolvedOptions` reports.
  public var resolvedComponents: DateTimeComponents {
    DateTimeSkeleton.components(of: parsedPattern)
  }

  /// The hour cycle the pattern's hours count by, or nil without an hour.
  public var resolvedHourCycle: String? {
    parsedPattern.fieldLetters.lazy.compactMap { DateTimeSkeleton.hourCycle(ofLetter: $0) }.first
  }

  /// The locale's pattern for the options: its date and time styles, or the
  /// best match of its available formats for the components' skeleton,
  /// with the hours counted by the hour cycle asked for.
  static func pattern(for options: DateTimeFormatOptions) -> String {
    let locale = Locale(identifier: options.foundationIdentifier)
    let chosen: String
    if options.dateStyle != nil || options.timeStyle != nil {
      let formatter = DateFormatter()
      formatter.locale = locale
      formatter.dateStyle = options.dateStyle?.formatterStyle ?? .none
      formatter.timeStyle = options.timeStyle?.formatterStyle ?? .none
      chosen = formatter.dateFormat ?? ""
    } else {
      let skeleton = DateTimeSkeleton.skeleton(
        of: options.components, hourCycle: options.hourCycle)
      chosen = DateFormatter.dateFormat(fromTemplate: skeleton, options: 0, locale: locale) ?? ""
    }
    guard let hourCycle = options.hourCycle else { return chosen }
    let hourLetter = DateTimeSkeleton.hourLetter(hourCycle)
    return DateTimePattern(parsing: chosen).written { letter in
      DateTimeSkeleton.hourCycle(ofLetter: letter) != nil ? hourLetter : letter
    }
  }

  /// FormatDateTimePattern ( dateTimeFormat, patternParts, x ) for a time
  /// value already clipped: each field of the pattern written as Foundation
  /// writes it alone, between the pattern's literals.
  ///
  /// ECMA-402 section 11.5.5: <https://tc39.es/ecma402/#sec-formatdatetimepattern>
  public func parts(ofEpochMilliseconds milliseconds: Double) -> [DateTimeFormatPart] {
    let date = Date(timeIntervalSince1970: milliseconds / 1000)
    return parts(of: parsedPattern.pieces, at: date, formatter: makeFormatter())
  }

  /// Pieces of a pattern written at a date by a formatter of the format's.
  func parts(of pieces: [DateTimePattern.Piece], at date: Date, formatter: DateFormatter)
    -> [DateTimeFormatPart]
  {
    var parts: [DateTimeFormatPart] = []
    for piece in pieces {
      switch piece {
      case .literal(let text):
        parts.append(DateTimeFormatPart(type: .literal, value: text))
      case .field(let letter, let count):
        formatter.dateFormat = String(repeating: letter, count: count)
        let value =
          proposalEraFieldText(letter: letter, count: count, at: date, formatter: formatter)
          ?? formatter.string(from: date)
        let type = DateTimeFormatPartType(patternLetter: letter) ?? .literal
        parts.append(DateTimeFormatPart(type: type, value: value))
      }
    }
    return parts
  }

  /// A formatter in the locale, calendar, numbering system, and time zone,
  /// with the Gregorian calendar proleptic, as ECMA-402's is.
  func makeFormatter() -> DateFormatter {
    let formatter = DateFormatter()
    let locale = Locale(identifier: options.foundationIdentifier)
    let timeZone = Self.timeZone(options.timeZone)
    formatter.locale = locale
    var calendar = locale.calendar
    calendar.timeZone = timeZone
    formatter.calendar = calendar
    formatter.timeZone = timeZone
    formatter.gregorianStartDate = Date.distantPast
    return formatter
  }

  /// A time zone by its IANA name or its offset from UTC (`+05:30`).
  static func timeZone(_ name: String) -> TimeZone {
    if let first = name.first, first == "+" || first == "-" {
      let digits = name.dropFirst().filter(\.isNumber).compactMap(\.wholeNumberValue)
      let hours = digits.count >= 2 ? digits[0] * 10 + digits[1] : 0
      let minutes = digits.count >= 4 ? digits[2] * 10 + digits[3] : 0
      let seconds = (hours * 3600 + minutes * 60) * (first == "-" ? -1 : 1)
      return TimeZone(secondsFromGMT: seconds) ?? .gmt
    }
    return TimeZone(identifier: name) ?? .gmt
  }
}

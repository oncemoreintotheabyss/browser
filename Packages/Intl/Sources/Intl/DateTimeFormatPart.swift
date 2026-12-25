/// One piece of a formatted date and time, as Intl.DateTimeFormat's
/// `formatToParts` gives it.
public struct DateTimeFormatPart: Hashable, Sendable {
  public let type: DateTimeFormatPartType
  public let value: String

  public init(type: DateTimeFormatPartType, value: String) {
    self.type = type
    self.value = value
  }
}

/// The kinds of piece a formatted date and time has, each raw value the
/// `type` `formatToParts` writes.
public enum DateTimeFormatPartType: String, Hashable, Sendable {
  case day
  case dayPeriod
  case era
  case fractionalSecond
  case hour
  case literal
  case minute
  case month
  case relatedYear
  case second
  case timeZoneName
  case weekday
  case year
  case yearName

  /// The kind of piece a UTS 35 pattern letter writes, or nil for a
  /// letter ECMA-402 has no part for.
  init?(patternLetter letter: Character) {
    switch letter {
    case "G": self = .era
    case "y", "Y", "u": self = .year
    case "U": self = .yearName
    case "r": self = .relatedYear
    case "M", "L": self = .month
    case "d": self = .day
    case "E", "c", "e": self = .weekday
    case "a", "b", "B": self = .dayPeriod
    case "h", "H", "K", "k": self = .hour
    case "m": self = .minute
    case "s": self = .second
    case "S": self = .fractionalSecond
    case "z", "Z", "O", "v", "V", "X", "x": self = .timeZoneName
    default: return nil
    }
  }
}

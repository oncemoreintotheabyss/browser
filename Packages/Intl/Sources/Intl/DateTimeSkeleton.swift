/// The translation between ECMA-402's date and time components and UTS 35's
/// pattern letters: a skeleton that asks for the components, and the
/// components a pattern shows.
enum DateTimeSkeleton {
  /// The skeleton of the components, such as `yMMMd` or `jjmm`, with the
  /// hour letter of the hour cycle, or `j` for the locale's.
  static func skeleton(of components: DateTimeComponents, hourCycle: String?) -> String {
    var skeleton = ""
    skeleton += letters("G", components.era, ["short": 1, "long": 4, "narrow": 5])
    skeleton += letters("y", components.year, ["numeric": 1, "2-digit": 2])
    skeleton += letters("M", components.month, monthCounts)
    skeleton += letters("E", components.weekday, ["short": 1, "long": 4, "narrow": 5])
    skeleton += letters("d", components.day, ["numeric": 1, "2-digit": 2])
    skeleton += letters("B", components.dayPeriod, ["short": 1, "long": 4, "narrow": 5])
    skeleton += letters(hourLetter(hourCycle), components.hour, ["numeric": 1, "2-digit": 2])
    skeleton += letters("m", components.minute, ["numeric": 1, "2-digit": 2])
    skeleton += letters("s", components.second, ["numeric": 1, "2-digit": 2])
    if let digits = components.fractionalSecondDigits {
      skeleton += String(repeating: "S", count: digits)
    }
    skeleton += letters("z", components.timeZoneName, timeZoneNameLetters)
    return skeleton
  }

  static let monthCounts = ["numeric": 1, "2-digit": 2, "short": 3, "long": 4, "narrow": 5]

  static let timeZoneNameLetters = [
    "short": 1, "long": 4, "shortOffset": 1, "longOffset": 4, "shortGeneric": 1,
    "longGeneric": 4,
  ]

  private static func letters(_ letter: Character, _ value: String?, _ counts: [String: Int])
    -> String
  {
    guard let value, let count = counts[value] else { return "" }
    if letter == "z" { return String(repeating: timeZoneLetter(value), count: count) }
    return String(repeating: letter, count: count)
  }

  /// The pattern letter of a time zone name's style.
  static func timeZoneLetter(_ style: String) -> Character {
    switch style {
    case "shortOffset", "longOffset": "O"
    case "shortGeneric", "longGeneric": "v"
    default: "z"
    }
  }

  /// The hour letter of an hour cycle: `K` for h11 (0 to 11), `h` for h12
  /// (1 to 12), `H` for h23 (0 to 23), `k` for h24 (1 to 24), and `j` for
  /// the locale's.
  static func hourLetter(_ hourCycle: String?) -> Character {
    switch hourCycle {
    case "h11": "K"
    case "h12": "h"
    case "h23": "H"
    case "h24": "k"
    default: "j"
    }
  }

  /// The hour cycle an hour letter counts by.
  static func hourCycle(ofLetter letter: Character) -> String? {
    switch letter {
    case "K": "h11"
    case "h": "h12"
    case "H": "h23"
    case "k": "h24"
    default: nil
    }
  }

  /// The components a pattern shows, each by the width of its field.
  static func components(of pattern: DateTimePattern) -> DateTimeComponents {
    var components = DateTimeComponents()
    for piece in pattern.pieces {
      guard case .field(let letter, let count) = piece else { continue }
      apply(letter, count, to: &components)
    }
    return components
  }

  private static func apply(
    _ letter: Character, _ count: Int, to components: inout DateTimeComponents
  ) {
    let numeric = count == 2 ? "2-digit" : "numeric"
    let text = count == 4 ? "long" : count == 5 ? "narrow" : "short"
    switch letter {
    case "G": components.era = text
    case "y", "Y", "u", "r": components.year = numeric
    case "M", "L": components.month = count <= 2 ? numeric : text
    case "d": components.day = numeric
    case "E", "c", "e": components.weekday = count <= 3 ? "short" : text
    case "B", "b": components.dayPeriod = text
    case "h", "H", "K", "k": components.hour = numeric
    case "m": components.minute = numeric
    case "s": components.second = numeric
    case "S": components.fractionalSecondDigits = min(count, 3)
    case "z": components.timeZoneName = count == 4 ? "long" : "short"
    case "O": components.timeZoneName = count == 4 ? "longOffset" : "shortOffset"
    case "v": components.timeZoneName = count == 4 ? "longGeneric" : "shortGeneric"
    default: break
    }
  }
}

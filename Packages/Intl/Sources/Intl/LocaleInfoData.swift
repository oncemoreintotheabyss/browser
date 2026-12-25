/// The CLDR tables behind Intl.Locale's info methods, read once from the
/// package's resources. Every key is in lowercase.
struct LocaleInfoData: Sendable {
  static let standard = LocaleInfoData()

  /// A region's calendars, most preferred first.
  let calendars: [String: [String]]
  /// A region's or a language-region's hour cycles, most preferred first.
  let hourCycles: [String: [String]]
  /// A locale's numbering systems, its default first.
  let numberingSystems: [String: [String]]
  /// A script's direction, `ltr` or `rtl`.
  let scriptDirections: [String: String]
  /// A region's time zones, by their IANA names.
  let timeZones: [String: [String]]
  /// A region's first day of the week, 1 for Monday to 7 for Sunday.
  let firstDays: [String: Int]
  /// A region's weekend days, in ascending order.
  let weekends: [String: [Int]]

  private init() {
    calendars = Self.lists(named: "calendar-preferences")
    hourCycles = Self.lists(named: "hour-cycles")
    numberingSystems = Self.lists(named: "numbering-systems")
    scriptDirections = LocaleDataResource.pairs(named: "script-directions")
    var timeZones: [String: [String]] = [:]
    for record in LocaleDataResource.records(named: "time-zones") where record.count == 2 {
      timeZones[record[0], default: []].append(record[1])
    }
    self.timeZones = timeZones
    var firstDays: [String: Int] = [:]
    var weekends: [String: [Int]] = [:]
    for record in LocaleDataResource.records(named: "week-data") {
      let days = record.dropFirst(2).compactMap { Int($0) }
      switch (record.first, days.count) {
      case ("firstday", 1): firstDays[record[1]] = days[0]
      case ("weekend", 2): weekends[record[1]] = Self.days(from: days[0], through: days[1])
      default: continue
      }
    }
    self.firstDays = firstDays
    self.weekends = weekends
  }

  /// The days from `start` to `end`, going past Sunday to Monday if `end`
  /// comes first, in ascending order.
  private static func days(from start: Int, through end: Int) -> [Int] {
    guard start > end else { return Array(start...end) }
    return Array(1...end) + Array(start...7)
  }

  /// A resource of `key value...` lines as a dictionary.
  private static func lists(named name: String) -> [String: [String]] {
    var lists: [String: [String]] = [:]
    for record in LocaleDataResource.records(named: name) where record.count >= 2 {
      lists[record[0]] = Array(record.dropFirst())
    }
    return lists
  }
}

/// The Intl Locale Info proposal's operations behind Intl.Locale's `get`
/// methods, over a locale's canonical tag. A tag's keyword (`ca`, `co`,
/// `hc`, `nu`, `fw`) is the restricted value that replaces the locale's data.
///
/// Intl Locale Info: <https://tc39.es/proposal-intl-locale-info/>
public enum LocaleInfo {
  /// CalendarsOfLocale: the calendars of the locale's region, most
  /// preferred first, or `gregory` for a region without data.
  public static func calendars(of tag: LanguageTag) -> [String] {
    if let restricted = tag.keywordValue("ca") { return [restricted] }
    let data = LocaleInfoData.standard.calendars
    return data[RegionPreference(tag).lookupRegion(in: data)] ?? ["gregory"]
  }

  /// CollationsOfLocale: the root collations, `emoji` and `eor`, since there
  /// is no Intl.Collator with collations of its own yet.
  public static func collations(of tag: LanguageTag) -> [String] {
    if let restricted = tag.keywordValue("co") { return [restricted] }
    return ["emoji", "eor"]
  }

  /// HourCyclesOfLocale: the hour cycles of the locale's language in its
  /// region, or of the region, most preferred first, or `h23` without data.
  public static func hourCycles(of tag: LanguageTag) -> [String] {
    if let restricted = tag.keywordValue("hc") { return [restricted] }
    let data = LocaleInfoData.standard.hourCycles
    let region = RegionPreference(tag).lookupRegion(in: data)
    return data[tag.identifier.language + "-" + region] ?? data[region] ?? ["h23"]
  }

  /// NumberingSystemsOfLocale: the default and native numbering systems of
  /// the longest prefix of the locale with data, or `latn`.
  public static func numberingSystems(of tag: LanguageTag) -> [String] {
    if let restricted = tag.keywordValue("nu") { return [restricted] }
    let data = LocaleInfoData.standard.numberingSystems
    var subtags = tag.identifier.lowercaseSubtags
    while !subtags.isEmpty {
      if let systems = data[subtags.joined(separator: "-")] { return systems }
      subtags.removeLast()
    }
    return ["latn"]
  }

  /// TimeZonesOfLocale: the time zones of the locale's region subtag in code
  /// unit order, or nil for a locale without one.
  public static func timeZones(of tag: LanguageTag) -> [String]? {
    guard let region = tag.identifier.region else { return nil }
    return (LocaleInfoData.standard.timeZones[region] ?? []).sorted()
  }

  /// LocaleDirection: `rtl` or `ltr` for the locale's script, or its likely
  /// script, or nil where that is unknown.
  public static func textDirection(of tag: LanguageTag) -> String? {
    guard let script = tag.identifier.script ?? tag.identifier.addingLikelySubtags.script
    else { return nil }
    return LocaleInfoData.standard.scriptDirections[script]
  }

  /// WeekInfoOfLocale: the region's first day and weekend, the first day
  /// overridden by the `fw` keyword.
  public static func weekInfo(of tag: LanguageTag) -> WeekInfo {
    let data = LocaleInfoData.standard
    let preference = RegionPreference(tag)
    let firstDay =
      data.firstDays[preference.lookupRegion(in: data.firstDays)] ?? data.firstDays["001"]
    let weekend = data.weekends[preference.lookupRegion(in: data.weekends)] ?? data.weekends["001"]
    let override = tag.keywordValue("fw").flatMap { WeekInfo.weekdays[$0] }
    return WeekInfo(firstDay: override ?? firstDay ?? 1, weekend: weekend ?? [6, 7])
  }
}

/// A locale's week: its first day and its weekend days in ascending order,
/// each from 1 for Monday to 7 for Sunday.
public struct WeekInfo: Hashable, Sendable {
  /// The `fw` keyword's values, StringToWeekdayValue.
  static let weekdays = ["mon": 1, "tue": 2, "wed": 3, "thu": 4, "fri": 5, "sat": 6, "sun": 7]

  public let firstDay: Int
  public let weekend: [Int]

  public init(firstDay: Int, weekend: [Int]) {
    self.firstDay = firstDay
    self.weekend = weekend
  }
}

extension LanguageTag {
  /// UnicodeExtensionValue: a keyword's value, empty for a keyword without
  /// one, or nil for a key the tag does not have.
  func keywordValue(_ key: String) -> String? {
    unicodeExtension?.keywords.first { $0.key == key }?.value.joined(separator: "-")
  }
}

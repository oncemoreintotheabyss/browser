import Intl
import JSHeap

/// Which components a CreateDateTimeFormat caller needs, and which it
/// fills in when none are asked for.
enum DateTimeFormatNeed {
  case all
  case any
  case date
  case time
}

/// Reading Table 16's component options and the styles, as
/// CreateDateTimeFormat does.
extension JSRuntime {
  /// The component options in Table 16's order, and whether any was given.
  ///
  /// ECMA-402 section 11.1.2 steps 36 and 37: <https://tc39.es/ecma402/#sec-createdatetimeformat>
  mutating func dateTimeComponentOptions(_ options: JSObject)
    throws(JSThrow) -> (components: DateTimeComponents, explicit: Bool)
  {
    let texts = ["narrow", "short", "long"]
    let numbers = ["2-digit", "numeric"]
    var components = DateTimeComponents()
    components.weekday = try stringOption(options, "weekday", allowed: texts)
    components.era = try stringOption(options, "era", allowed: texts)
    components.year = try stringOption(options, "year", allowed: numbers)
    components.month = try stringOption(options, "month", allowed: numbers + texts)
    components.day = try stringOption(options, "day", allowed: numbers)
    components.dayPeriod = try stringOption(options, "dayPeriod", allowed: texts)
    components.hour = try stringOption(options, "hour", allowed: numbers)
    components.minute = try stringOption(options, "minute", allowed: numbers)
    components.second = try stringOption(options, "second", allowed: numbers)
    let digits = try get(
      options, heap.propertyKey("fractionalSecondDigits"), receiver: .object(options))
    components.fractionalSecondDigits = try defaultNumberOption(
      digits, "fractionalSecondDigits", minimum: 1, maximum: 3)
    let timeZoneNames = [
      "short", "long", "shortOffset", "longOffset", "shortGeneric", "longGeneric",
    ]
    components.timeZoneName = try stringOption(options, "timeZoneName", allowed: timeZoneNames)
    return (components, !components.isEmpty)
  }

  /// The components with the defaults filled in when none of those the
  /// caller needs were asked for.
  ///
  /// ECMA-402 section 11.1.2 step 43: <https://tc39.es/ecma402/#sec-createdatetimeformat>
  static func withDefaults(
    _ components: DateTimeComponents, required: DateTimeFormatNeed,
    defaults: DateTimeFormatNeed
  ) -> DateTimeComponents {
    var needDefaults = true
    if required == .date || required == .any, components.hasDateComponent {
      needDefaults = false
    }
    if required == .time || required == .any, components.hasTimeComponent {
      needDefaults = false
    }
    guard needDefaults else { return components }
    var filled = components
    if defaults == .date || defaults == .all {
      filled.year = "numeric"
      filled.month = "numeric"
      filled.day = "numeric"
    }
    if defaults == .time || defaults == .all {
      filled.hour = "numeric"
      filled.minute = "numeric"
      filled.second = "numeric"
    }
    return filled
  }

  /// The hour cycle: `hour12`'s choice of the locale's 12-hour or 24-hour
  /// cycle, else the one asked for, else the locale's.
  static func resolvedHourCycle(hour12: Bool?, requested: String?, dataLocale: String)
    -> String
  {
    let localeCycle = DateTimeFormat.defaultHourCycle(locale: dataLocale)
    switch hour12 {
    case true?: return localeCycle == "h11" ? "h11" : "h12"
    case false?: return localeCycle == "h24" ? "h24" : "h23"
    case nil: return requested ?? localeCycle
    }
  }
}

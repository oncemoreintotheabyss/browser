import Intl
import JSHeap

/// The internal slots of an Intl.DateTimeFormat: [[Locale]] and the Intl
/// package's options, which hold [[Calendar]], [[NumberingSystem]],
/// [[TimeZone]], the hour cycle, the components shown, [[DateStyle]], and
/// [[TimeStyle]]; and the components the options asked for, before the
/// defaults, which choose the formats of Temporal objects.
struct DateTimeFormatRecord {
  var locale: String
  var options: DateTimeFormatOptions
  var requested: DateTimeComponents

  /// The slots as optional strings, in the order they are stored, with
  /// `fractionalSecondDigits` written as a string.
  var strings: [String?] {
    let options = options
    return [
      locale, options.locale, options.calendar, options.numberingSystem, options.timeZone,
      options.hourCycle, options.dateStyle?.rawValue, options.timeStyle?.rawValue,
    ] + Self.strings(of: options.components) + Self.strings(of: requested)
  }

  static let stringCount = 30

  init(locale: String, options: DateTimeFormatOptions, requested: DateTimeComponents) {
    self.locale = locale
    self.options = options
    self.requested = requested
  }

  init(strings text: [String?]) {
    let options = DateTimeFormatOptions(
      locale: text[1] ?? "", calendar: text[2] ?? "gregory", numberingSystem: text[3] ?? "latn",
      timeZone: text[4] ?? "UTC", hourCycle: text[5], components: Self.components(text[8..<19]),
      dateStyle: text[6].flatMap(DateTimeStyle.init(rawValue:)),
      timeStyle: text[7].flatMap(DateTimeStyle.init(rawValue:)))
    self.init(
      locale: text[0] ?? "", options: options, requested: Self.components(text[19..<30]))
  }

  /// A component record's eleven slots.
  static func strings(of components: DateTimeComponents) -> [String?] {
    [
      components.weekday, components.era, components.year, components.month, components.day,
      components.dayPeriod, components.hour, components.minute, components.second,
      components.fractionalSecondDigits.map(String.init), components.timeZoneName,
    ]
  }

  /// The component record of eleven slots.
  static func components(_ slots: ArraySlice<String?>) -> DateTimeComponents {
    let text = Array(slots)
    return DateTimeComponents(
      weekday: text[0], era: text[1], year: text[2], month: text[3], day: text[4],
      dayPeriod: text[5], hour: text[6], minute: text[7], second: text[8],
      fractionalSecondDigits: text[9].flatMap { Int($0) }, timeZoneName: text[10])
  }
}

extension JSRuntime {
  /// Stores a record in an object's slots, one value per slot, with
  /// [[BoundFormat]] undefined.
  mutating func setDateTimeFormatRecord(_ record: DateTimeFormatRecord, of object: JSObject) {
    let strings = record.strings.map { string in
      string.map { JSValue.string(heap.makeString($0)) } ?? .undefined
    }
    heap.withInternalSlots(of: object) { $0.values = strings + [.undefined] }
  }

  /// The record of an Intl.DateTimeFormat, or nil for anything else.
  func dateTimeFormatRecord(of value: JSValue) -> DateTimeFormatRecord? {
    let count = DateTimeFormatRecord.stringCount
    guard hasSlots(value, .intlDateTimeFormat), let object = value.object,
      let values = heap.internalSlots(of: object)?.values, values.count == count + 1
    else { return nil }
    let strings = values[0..<count].map { $0.string.map { heap.repairedSwiftString(of: $0) } }
    return DateTimeFormatRecord(strings: strings)
  }

  /// [[BoundFormat]] of an Intl.DateTimeFormat: undefined until `format` is
  /// first read.
  func boundDateTimeFormat(of dateTimeFormat: JSObject) -> JSValue {
    heap.internalSlots(of: dateTimeFormat)?.values.last ?? .undefined
  }

  mutating func setBoundDateTimeFormat(_ function: JSObject, of dateTimeFormat: JSObject) {
    heap.withInternalSlots(of: dateTimeFormat) {
      $0.values[$0.values.count - 1] = .object(function)
    }
  }
}

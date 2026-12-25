import Intl
import JSHeap

/// The internal slots of an Intl.DateTimeFormat: [[Locale]] and the Intl
/// package's options, which hold [[Calendar]], [[NumberingSystem]],
/// [[TimeZone]], the hour cycle, the components asked for, [[DateStyle]],
/// and [[TimeStyle]].
struct DateTimeFormatRecord {
  var locale: String
  var options: DateTimeFormatOptions

  /// The slots as optional strings, in the order they are stored, with
  /// `fractionalSecondDigits` written as a string.
  var strings: [String?] {
    let options = options
    let components = options.components
    return [
      locale, options.locale, options.calendar, options.numberingSystem, options.timeZone,
      options.hourCycle, options.dateStyle?.rawValue, options.timeStyle?.rawValue,
      components.weekday, components.era, components.year, components.month, components.day,
      components.dayPeriod, components.hour, components.minute, components.second,
      components.fractionalSecondDigits.map(String.init), components.timeZoneName,
    ]
  }

  static let stringCount = 19

  init(locale: String, options: DateTimeFormatOptions) {
    self.locale = locale
    self.options = options
  }

  init(strings text: [String?]) {
    let components = DateTimeComponents(
      weekday: text[8], era: text[9], year: text[10], month: text[11], day: text[12],
      dayPeriod: text[13], hour: text[14], minute: text[15], second: text[16],
      fractionalSecondDigits: text[17].flatMap { Int($0) }, timeZoneName: text[18])
    let options = DateTimeFormatOptions(
      locale: text[1] ?? "", calendar: text[2] ?? "gregory", numberingSystem: text[3] ?? "latn",
      timeZone: text[4] ?? "UTC", hourCycle: text[5], components: components,
      dateStyle: text[6].flatMap(DateTimeStyle.init(rawValue:)),
      timeStyle: text[7].flatMap(DateTimeStyle.init(rawValue:)))
    self.init(locale: text[0] ?? "", options: options)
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

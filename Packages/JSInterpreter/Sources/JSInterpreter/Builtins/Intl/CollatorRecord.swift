import Intl
import JSHeap

/// The internal slots of an Intl.Collator: [[Locale]], the data locale, and
/// the Intl package's options, which hold [[Usage]], [[Sensitivity]],
/// [[IgnorePunctuation]], [[Collation]], [[Numeric]], and [[CaseFirst]].
struct CollatorRecord {
  var locale: String
  var options: CollatorOptions

  /// The slots as strings, in the order they are stored.
  var strings: [String] {
    [
      locale, options.locale, options.usage.rawValue, options.sensitivity.rawValue,
      String(options.ignorePunctuation), options.collation, String(options.numeric),
      options.caseFirst.rawValue,
    ]
  }

  static let stringCount = 8

  init(locale: String, options: CollatorOptions) {
    self.locale = locale
    self.options = options
  }

  init(strings text: [String]) {
    let options = CollatorOptions(
      locale: text[1], usage: CollatorUsage(rawValue: text[2]) ?? .sort,
      sensitivity: CollatorSensitivity(rawValue: text[3]) ?? .variant,
      ignorePunctuation: text[4] == "true", numeric: text[6] == "true",
      caseFirst: CollatorCaseFirst(rawValue: text[7]) ?? .false, collation: text[5])
    self.init(locale: text[0], options: options)
  }
}

extension JSRuntime {
  /// Stores a record in an object's slots, one value per slot, with
  /// [[BoundCompare]] undefined.
  mutating func setCollatorRecord(_ record: CollatorRecord, of object: JSObject) {
    let values = record.strings.map { JSValue.string(heap.makeString($0)) } + [.undefined]
    heap.withInternalSlots(of: object) { $0.values = values }
  }

  /// The record of an Intl.Collator, or nil for anything else.
  func collatorRecord(of value: JSValue) -> CollatorRecord? {
    let count = CollatorRecord.stringCount
    guard hasSlots(value, .intlCollator), let object = value.object,
      let values = heap.internalSlots(of: object)?.values, values.count == count + 1
    else { return nil }
    let strings = values[0..<count].map { $0.string.map { heap.repairedSwiftString(of: $0) } ?? "" }
    return CollatorRecord(strings: strings)
  }

  /// [[BoundCompare]] of an Intl.Collator: undefined until `compare` is
  /// first read.
  func boundCompare(of collator: JSObject) -> JSValue {
    heap.internalSlots(of: collator)?.values.last ?? .undefined
  }

  mutating func setBoundCompare(_ function: JSObject, of collator: JSObject) {
    heap.withInternalSlots(of: collator) { $0.values[$0.values.count - 1] = .object(function) }
  }
}

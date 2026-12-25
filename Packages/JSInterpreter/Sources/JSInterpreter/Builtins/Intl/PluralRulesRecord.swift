import Intl
import JSHeap

/// The internal slots of an Intl.PluralRules: [[Locale]], [[Type]],
/// [[Notation]], [[CompactDisplay]], and the digit options.
struct PluralRulesRecord {
  var locale: String
  var type: PluralRuleType
  var notation: String
  var compactDisplay: String
  var digitSlots: DigitOptionSlots
}

extension JSRuntime {
  /// Stores a record in an object's slots, one value per slot.
  mutating func setPluralRulesRecord(_ record: PluralRulesRecord, of object: JSObject) {
    let strings = [
      record.locale, record.type.rawValue, record.notation, record.compactDisplay,
    ].map { JSValue.string(heap.makeString($0)) }
    let values = strings + slotValues(of: record.digitSlots)
    heap.withInternalSlots(of: object) { $0.values = values }
  }

  /// The record of an Intl.PluralRules, or nil for anything else.
  func pluralRulesRecord(of value: JSValue) -> PluralRulesRecord? {
    guard hasSlots(value, .intlPluralRules), let object = value.object,
      let values = heap.internalSlots(of: object)?.values,
      values.count == 4 + Self.digitOptionSlotCount
    else { return nil }
    let strings = values[0..<4].map { $0.string.map { heap.repairedSwiftString(of: $0) } ?? "" }
    return PluralRulesRecord(
      locale: strings[0], type: PluralRuleType(rawValue: strings[1]) ?? .cardinal,
      notation: strings[2], compactDisplay: strings[3],
      digitSlots: digitOptionSlots(from: values[4...]))
  }
}

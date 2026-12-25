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
  /// Stores a record in an object's slots, one value per slot, with
  /// undefined for the fraction or significant digits it leaves unset.
  mutating func setPluralRulesRecord(_ record: PluralRulesRecord, of object: JSObject) {
    let digits = record.digitSlots.digits
    let fraction = record.digitSlots.hasFractionDigits
    let significant = record.digitSlots.hasSignificantDigits
    let strings = [
      record.locale, record.type.rawValue, record.notation, record.compactDisplay,
      digits.roundingMode.rawValue, digits.roundingType.rawValue,
      record.digitSlots.roundingPriority,
      digits.trailingZeroDisplay.rawValue,
    ].map { JSValue.string(heap.makeString($0)) }
    let numbers: [JSValue] = [
      .number(Double(digits.minimumIntegerDigits)),
      fraction ? .number(Double(digits.minimumFractionDigits)) : .undefined,
      fraction ? .number(Double(digits.maximumFractionDigits)) : .undefined,
      significant ? .number(Double(digits.minimumSignificantDigits)) : .undefined,
      significant ? .number(Double(digits.maximumSignificantDigits)) : .undefined,
      .number(Double(digits.roundingIncrement)),
    ]
    heap.withInternalSlots(of: object) { $0.values = strings + numbers }
  }

  /// The record of an Intl.PluralRules, or nil for anything else.
  func pluralRulesRecord(of value: JSValue) -> PluralRulesRecord? {
    guard hasSlots(value, .intlPluralRules), let object = value.object,
      let values = heap.internalSlots(of: object)?.values, values.count == 14
    else { return nil }
    let strings = values[0..<8].map { $0.string.map { heap.repairedSwiftString(of: $0) } ?? "" }
    let numbers = values[8...].map { $0.number.map { Int($0) } }
    let digits = NumberDigitOptions(
      minimumIntegerDigits: numbers[0] ?? 1, minimumFractionDigits: numbers[1] ?? 0,
      maximumFractionDigits: numbers[2] ?? 3, minimumSignificantDigits: numbers[3] ?? 1,
      maximumSignificantDigits: numbers[4] ?? 21, roundingIncrement: numbers[5] ?? 1,
      roundingMode: NumberRoundingMode(rawValue: strings[4]) ?? .halfExpand,
      roundingType: NumberRoundingType(rawValue: strings[5]) ?? .fractionDigits,
      trailingZeroDisplay: NumberTrailingZeroDisplay(rawValue: strings[7]) ?? .auto)
    let slots = DigitOptionSlots(
      digits: digits, hasFractionDigits: numbers[1] != nil, hasSignificantDigits: numbers[3] != nil,
      roundingPriority: strings[6])
    return PluralRulesRecord(
      locale: strings[0], type: PluralRuleType(rawValue: strings[1]) ?? .cardinal,
      notation: strings[2], compactDisplay: strings[3], digitSlots: slots)
  }
}

import Intl
import JSHeap

/// The internal slots of an Intl.NumberFormat that `resolvedOptions`
/// shows and formatting reads, before [[BoundFormat]]. A currency, a unit,
/// and grouping are nil where the slot is absent or false.
struct NumberFormatRecord {
  var locale: String
  var dataLocale: String
  var numberingSystem: String
  var style: String
  var currency: String?
  var currencyDisplay: String
  var currencySign: String
  var unit: String?
  var unitDisplay: String
  var notation: String
  var compactDisplay: String
  var useGrouping: String?
  var signDisplay: String
  var digitSlots: DigitOptionSlots

  /// The fields that are strings, in the order the slots keep them.
  var strings: [String?] {
    [
      locale, dataLocale, numberingSystem, style, currency, currencyDisplay, currencySign, unit,
      unitDisplay, notation, compactDisplay, useGrouping, signDisplay,
    ]
  }

  static let stringCount = 13

  /// What PartitionNumberPattern formats by.
  var formatOptions: NumberFormatOptions {
    let grouping: NumberGrouping =
      switch useGrouping {
      case "always": .always
      case "auto": .auto
      case "min2": .min2
      default: .never
      }
    return NumberFormatOptions(
      locale: dataLocale, numberingSystem: numberingSystem, style: numberStyle,
      signDisplay: NumberSignDisplay(rawValue: signDisplay) ?? .auto, grouping: grouping,
      digitOptions: digitSlots.digits, notation: numberNotation)
  }

  /// The notation, with the compact display for the compact notation.
  var numberNotation: NumberNotation {
    switch notation {
    case "compact": .compact(CompactDisplay(rawValue: compactDisplay) ?? .short)
    case "engineering": .engineering
    case "scientific": .scientific
    default: .standard
    }
  }

  /// The style PartitionNumberPattern writes, with the currency's or the
  /// unit's slots.
  var numberStyle: NumberStyle {
    if style == "percent" { return .percent }
    if style == "unit", let unit {
      return .unit(
        UnitFormatOptions(unit: unit, display: UnitDisplay(rawValue: unitDisplay) ?? .short))
    }
    guard style == "currency", let currency else { return .decimal }
    let options = CurrencyFormatOptions(
      code: currency, display: CurrencyDisplay(rawValue: currencyDisplay) ?? .symbol,
      sign: CurrencySign(rawValue: currencySign) ?? .standard)
    return .currency(options)
  }
}

extension NumberFormatRecord {
  init(strings values: [String?], digitSlots: DigitOptionSlots) {
    let text = values.map { $0 ?? "" }
    self.init(
      locale: text[0], dataLocale: text[1], numberingSystem: text[2], style: text[3],
      currency: values[4], currencyDisplay: text[5], currencySign: text[6], unit: values[7],
      unitDisplay: text[8], notation: text[9], compactDisplay: text[10], useGrouping: values[11],
      signDisplay: text[12], digitSlots: digitSlots)
  }
}

extension JSRuntime {
  /// Stores a record in an object's slots, one value per slot, with
  /// [[BoundFormat]] undefined.
  mutating func setNumberFormatRecord(_ record: NumberFormatRecord, of object: JSObject) {
    let strings = record.strings.map { string in
      string.map { JSValue.string(heap.makeString($0)) } ?? .undefined
    }
    let values = strings + slotValues(of: record.digitSlots) + [.undefined]
    heap.withInternalSlots(of: object) { $0.values = values }
  }

  /// The record of an Intl.NumberFormat, or nil for anything else.
  func numberFormatRecord(of value: JSValue) -> NumberFormatRecord? {
    let count = NumberFormatRecord.stringCount
    guard hasSlots(value, .intlNumberFormat), let object = value.object,
      let values = heap.internalSlots(of: object)?.values,
      values.count == count + Self.digitOptionSlotCount + 1
    else { return nil }
    let strings = values[0..<count].map { $0.string.map { heap.repairedSwiftString(of: $0) } }
    let digitValues = values[count..<count + Self.digitOptionSlotCount]
    return NumberFormatRecord(strings: strings, digitSlots: digitOptionSlots(from: digitValues))
  }

  /// [[BoundFormat]] of an Intl.NumberFormat: undefined until `format` is
  /// first read.
  func boundFormat(of numberFormat: JSObject) -> JSValue {
    heap.internalSlots(of: numberFormat)?.values.last ?? .undefined
  }

  mutating func setBoundFormat(_ function: JSObject, of numberFormat: JSObject) {
    heap.withInternalSlots(of: numberFormat) { $0.values[$0.values.count - 1] = .object(function) }
  }
}

import Intl
import JSHeap

/// The digit options as an Intl object keeps them in its slots: four
/// strings, then six numbers, with undefined for the fraction or
/// significant digits SetNumberFormatDigitOptions leaves unset.
extension JSRuntime {
  /// How many slot values the digit options take.
  static let digitOptionSlotCount = 10

  /// The digit options as slot values.
  mutating func slotValues(of slots: DigitOptionSlots) -> [JSValue] {
    let digits = slots.digits
    let fraction = slots.hasFractionDigits
    let significant = slots.hasSignificantDigits
    let strings = [
      digits.roundingMode.rawValue, digits.roundingType.rawValue, slots.roundingPriority,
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
    return strings + numbers
  }

  /// The digit options slot values hold.
  func digitOptionSlots(from values: ArraySlice<JSValue>) -> DigitOptionSlots {
    let start = values.startIndex
    let strings = values[start..<start + 4].map {
      $0.string.map { heap.repairedSwiftString(of: $0) } ?? ""
    }
    let numbers = values[(start + 4)...].map { $0.number.map { Int($0) } }
    let digits = NumberDigitOptions(
      minimumIntegerDigits: numbers[0] ?? 1, minimumFractionDigits: numbers[1] ?? 0,
      maximumFractionDigits: numbers[2] ?? 3, minimumSignificantDigits: numbers[3] ?? 1,
      maximumSignificantDigits: numbers[4] ?? 21, roundingIncrement: numbers[5] ?? 1,
      roundingMode: NumberRoundingMode(rawValue: strings[0]) ?? .halfExpand,
      roundingType: NumberRoundingType(rawValue: strings[1]) ?? .fractionDigits,
      trailingZeroDisplay: NumberTrailingZeroDisplay(rawValue: strings[3]) ?? .auto)
    return DigitOptionSlots(
      digits: digits, hasFractionDigits: numbers[1] != nil, hasSignificantDigits: numbers[3] != nil,
      roundingPriority: strings[2])
  }

  /// The digit options in `resolvedOptions`' order, from
  /// minimumIntegerDigits to the significant digits, without the slots
  /// left undefined.
  mutating func resolvedDigitOptions(_ slots: DigitOptionSlots) -> [(String, JSValue)] {
    let digits = slots.digits
    var options: [(String, JSValue)] = [
      ("minimumIntegerDigits", .number(Double(digits.minimumIntegerDigits)))
    ]
    if slots.hasFractionDigits {
      options.append(("minimumFractionDigits", .number(Double(digits.minimumFractionDigits))))
      options.append(("maximumFractionDigits", .number(Double(digits.maximumFractionDigits))))
    }
    if slots.hasSignificantDigits {
      options.append(("minimumSignificantDigits", .number(Double(digits.minimumSignificantDigits))))
      options.append(("maximumSignificantDigits", .number(Double(digits.maximumSignificantDigits))))
    }
    return options
  }

  /// The rounding options in `resolvedOptions`' order.
  mutating func resolvedRoundingOptions(_ slots: DigitOptionSlots) -> [(String, JSValue)] {
    let digits = slots.digits
    return [
      ("roundingIncrement", .number(Double(digits.roundingIncrement))),
      ("roundingMode", .string(heap.makeString(digits.roundingMode.rawValue))),
      ("roundingPriority", .string(heap.makeString(slots.roundingPriority))),
      ("trailingZeroDisplay", .string(heap.makeString(digits.trailingZeroDisplay.rawValue))),
    ]
  }
}

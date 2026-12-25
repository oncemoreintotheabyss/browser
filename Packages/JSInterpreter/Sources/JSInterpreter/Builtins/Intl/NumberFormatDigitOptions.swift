import Intl
import JSHeap

/// The slots SetNumberFormatDigitOptions sets: the digit options, whether
/// the fraction digits and the significant digits are set at all (a slot
/// left undefined is left out of `resolvedOptions`), and
/// [[ComputedRoundingPriority]].
struct DigitOptionSlots {
  var digits: NumberDigitOptions
  var hasFractionDigits: Bool
  var hasSignificantDigits: Bool
  var roundingPriority: String
}

/// The digit options as read, before SetNumberFormatDigitOptions resolves
/// them.
private struct RequestedDigits {
  var minimumFraction: JSValue
  var maximumFraction: JSValue
  var minimumSignificant: JSValue
  var maximumSignificant: JSValue

  var hasFraction: Bool { !minimumFraction.isUndefined || !maximumFraction.isUndefined }
  var hasSignificant: Bool { !minimumSignificant.isUndefined || !maximumSignificant.isUndefined }
}

extension JSRuntime {
  static let roundingIncrements = [
    1, 2, 5, 10, 20, 25, 50, 100, 200, 250, 500, 1000, 2000, 2500, 5000,
  ]

  /// SetNumberFormatDigitOptions ( intlObj, options, mnfdDefault,
  /// mxfdDefault, notation ): reads the digit options in the
  /// specification's order and resolves them.
  ///
  /// ECMA-402 section 15.1.3: <https://tc39.es/ecma402/#sec-setnfdigitoptions>
  mutating func setNumberFormatDigitOptions(
    _ options: JSObject, minimumFractionDefault: Int, maximumFractionDefault: Int,
    notation: String
  ) throws(JSThrow) -> DigitOptionSlots {
    let minimumInteger = try numberOption(
      options, "minimumIntegerDigits", minimum: 1, maximum: 21, fallback: 1)
    let requested = RequestedDigits(
      minimumFraction: try get(
        options, heap.propertyKey("minimumFractionDigits"), receiver: .object(options)),
      maximumFraction: try get(
        options, heap.propertyKey("maximumFractionDigits"), receiver: .object(options)),
      minimumSignificant: try get(
        options, heap.propertyKey("minimumSignificantDigits"), receiver: .object(options)),
      maximumSignificant: try get(
        options, heap.propertyKey("maximumSignificantDigits"), receiver: .object(options)))
    let increment = try numberOption(
      options, "roundingIncrement", minimum: 1, maximum: 5000, fallback: 1)
    guard Self.roundingIncrements.contains(increment) else {
      throw makeError(.rangeError, "\(increment) is not a valid roundingIncrement")
    }
    let modes = NumberRoundingMode.allCases.map(\.rawValue)
    let mode = try stringOption(options, "roundingMode", allowed: modes) ?? "halfExpand"
    let priorities = ["auto", "morePrecision", "lessPrecision"]
    let priority = try stringOption(options, "roundingPriority", allowed: priorities) ?? "auto"
    let trailingZeros = ["auto", "stripIfInteger"]
    let trailing =
      try stringOption(options, "trailingZeroDisplay", allowed: trailingZeros) ?? "auto"
    let digits = NumberDigitOptions(
      minimumIntegerDigits: minimumInteger, roundingIncrement: increment,
      roundingMode: NumberRoundingMode(rawValue: mode) ?? .halfExpand,
      roundingType: .fractionDigits,
      trailingZeroDisplay: NumberTrailingZeroDisplay(rawValue: trailing) ?? .auto)
    var slots = DigitOptionSlots(
      digits: digits, hasFractionDigits: false, hasSignificantDigits: false,
      roundingPriority: priority)
    let fractionDefaults = (
      minimumFractionDefault, increment == 1 ? maximumFractionDefault : minimumFractionDefault
    )
    try resolveDigits(&slots, requested, fractionDefaults: fractionDefaults, notation: notation)
    if increment != 1 {
      guard slots.digits.roundingType == .fractionDigits else {
        throw makeError(.typeError, "roundingIncrement needs rounding by fraction digits")
      }
      guard slots.digits.maximumFractionDigits == slots.digits.minimumFractionDigits else {
        throw makeError(
          .rangeError, "roundingIncrement needs equal minimum and maximum fraction digits")
      }
    }
    return slots
  }

  /// Steps 15 to 23: which digits round, and their bounds.
  private mutating func resolveDigits(
    _ slots: inout DigitOptionSlots, _ requested: RequestedDigits,
    fractionDefaults: (minimum: Int, maximum: Int), notation: String
  ) throws(JSThrow) {
    var needSignificant = true
    var needFraction = true
    if slots.roundingPriority == "auto" {
      needSignificant = requested.hasSignificant
      if needSignificant || (!requested.hasFraction && notation == "compact") {
        needFraction = false
      }
    }
    if needSignificant {
      try resolveSignificantDigits(&slots.digits, requested)
    }
    if needFraction {
      try resolveFractionDigits(&slots.digits, requested, defaults: fractionDefaults)
    }
    slots.hasSignificantDigits = needSignificant
    slots.hasFractionDigits = needFraction
    if !needSignificant && !needFraction {
      slots.digits.minimumFractionDigits = 0
      slots.digits.maximumFractionDigits = 0
      slots.digits.minimumSignificantDigits = 1
      slots.digits.maximumSignificantDigits = 2
      slots.digits.roundingType = .morePrecision
      slots.roundingPriority = "morePrecision"
      slots.hasSignificantDigits = true
      slots.hasFractionDigits = true
    } else if slots.roundingPriority == "auto" {
      slots.digits.roundingType = needSignificant ? .significantDigits : .fractionDigits
    } else {
      slots.digits.roundingType =
        slots.roundingPriority == "morePrecision" ? .morePrecision : .lessPrecision
    }
  }

  private mutating func resolveSignificantDigits(
    _ digits: inout NumberDigitOptions, _ requested: RequestedDigits
  ) throws(JSThrow) {
    guard requested.hasSignificant else {
      digits.minimumSignificantDigits = 1
      digits.maximumSignificantDigits = 21
      return
    }
    let minimum =
      try defaultNumberOption(
        requested.minimumSignificant, "minimumSignificantDigits", minimum: 1, maximum: 21) ?? 1
    let maximum =
      try defaultNumberOption(
        requested.maximumSignificant, "maximumSignificantDigits", minimum: minimum, maximum: 21)
      ?? 21
    digits.minimumSignificantDigits = minimum
    digits.maximumSignificantDigits = maximum
  }

  private mutating func resolveFractionDigits(
    _ digits: inout NumberDigitOptions, _ requested: RequestedDigits,
    defaults: (minimum: Int, maximum: Int)
  ) throws(JSThrow) {
    guard requested.hasFraction else {
      digits.minimumFractionDigits = defaults.minimum
      digits.maximumFractionDigits = defaults.maximum
      return
    }
    let requestedMinimum = try defaultNumberOption(
      requested.minimumFraction, "minimumFractionDigits", minimum: 0, maximum: 100)
    let requestedMaximum = try defaultNumberOption(
      requested.maximumFraction, "maximumFractionDigits", minimum: 0, maximum: 100)
    switch (requestedMinimum, requestedMaximum) {
    case (nil, let maximum?):
      digits.minimumFractionDigits = min(defaults.minimum, maximum)
      digits.maximumFractionDigits = maximum
    case (let minimum?, nil):
      digits.minimumFractionDigits = minimum
      digits.maximumFractionDigits = max(defaults.maximum, minimum)
    case (let minimum?, let maximum?):
      guard minimum <= maximum else {
        throw makeError(.rangeError, "minimumFractionDigits is more than maximumFractionDigits")
      }
      digits.minimumFractionDigits = minimum
      digits.maximumFractionDigits = maximum
    case (nil, nil):
      break
    }
  }
}

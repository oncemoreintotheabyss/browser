/// Intl.DurationFormat's writing of a duration: each unit through
/// Intl.NumberFormat, the numeric ones as a clock, all put in a list by
/// Intl.ListFormat.
public struct DurationFormat: Sendable {
  public let options: DurationFormatOptions

  public init(_ options: DurationFormatOptions) {
    self.options = options
  }

  /// PartitionDurationFormatPattern ( durationFormat, duration ).
  ///
  /// ECMA-402: <https://tc39.es/ecma402/#sec-partitiondurationformatpattern>
  public func parts(of duration: DurationRecord) -> [DurationFormatPart] {
    var writer = DurationUnitWriter(options: options, duration: duration)
    var result: [[DurationFormatPart]] = []
    for unit in DurationUnit.allCases {
      let unitOptions = options.options(of: unit)
      if unitOptions.style.isNumeric {
        let numeric = writer.numericUnits(from: unit)
        if !numeric.isEmpty { result.append(numeric) }
        break
      }
      var value = duration.value(of: unit)
      let nextIsFraction = writer.nextIsFraction(unit)
      if nextIsFraction { value = writer.withFraction(value) }
      if !value.isZero || unitOptions.display == .always {
        result.append(writer.unitParts(value, unit: unit, fraction: nextIsFraction))
      }
      if nextIsFraction { break }
    }
    return listParts(result)
  }

  /// ListFormatParts ( durationFormat, partitionedPartsList ): the units'
  /// pieces put in a list of units, short for the `digital` style.
  ///
  /// ECMA-402: <https://tc39.es/ecma402/#sec-listformatparts>
  private func listParts(_ units: [[DurationFormatPart]]) -> [DurationFormatPart] {
    let style: ListFormatStyle =
      switch options.style {
      case .digital, .short: .short
      case .long: .long
      case .narrow: .narrow
      }
    let list = ListFormat(locale: options.locale, type: .unit, style: style)
    let strings = units.map { $0.map(\.value).joined() }
    var remaining = units.makeIterator()
    var flattened: [DurationFormatPart] = []
    for part in list.parts(of: strings) {
      switch part.type {
      case .element: flattened += remaining.next() ?? []
      case .literal: flattened.append(DurationFormatPart(type: .literal, value: part.value))
      }
    }
    return flattened
  }
}

/// One piece of a formatted duration, as Intl.DurationFormat's
/// `formatToParts` gives it: a piece of a number with the unit it writes,
/// or text between units.
public struct DurationFormatPart: Hashable, Sendable {
  public let type: NumberFormatPartType
  public let value: String
  /// The singular unit, such as `hour`, of a piece of a number; nil for a
  /// separator.
  public let unit: String?

  public init(type: NumberFormatPartType, value: String, unit: String? = nil) {
    self.type = type
    self.value = value
    self.unit = unit
  }
}

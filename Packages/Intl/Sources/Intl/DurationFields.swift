/// A duration to format: ECMA-402's Duration Record, each unit an integer,
/// all of one sign. Named apart from the engine's Temporal Duration Record.
///
/// ECMA-402: <https://tc39.es/ecma402/#sec-durationformat-records>
public struct DurationFields: Hashable, Sendable {
  private let values: [DurationUnit: DecimalValue]

  /// A duration of the units given, the rest zero. A negative zero is
  /// zero, as a mathematical value is.
  public init(_ values: [DurationUnit: DecimalValue]) {
    self.values = values.mapValues { $0.isZero ? Self.zero : $0 }
  }

  /// A unit's value, zero where it was not given.
  public func value(of unit: DurationUnit) -> DecimalValue {
    values[unit] ?? Self.zero
  }

  /// Whether any unit is below zero: DurationSign is -1.
  var isNegative: Bool {
    values.values.contains(where: \.isNegative)
  }

  private static let zero = DecimalValue(isNegative: false, digits: [], exponent: 0)
}

/// The slots of an Intl.NumberFormat of the unit style: [[Unit]] and
/// [[UnitDisplay]].
public struct UnitFormatOptions: Hashable, Sendable {
  /// A sanctioned single unit, such as `meter`, or one per another, such as
  /// `kilometer-per-hour`.
  public var unit: String
  public var display: UnitDisplay

  public init(unit: String, display: UnitDisplay) {
    self.unit = unit
    self.display = display
  }
}

/// How long the unit is written: Intl.NumberFormat's `unitDisplay` option,
/// each raw value the option's.
public enum UnitDisplay: String, Hashable, Sendable, CaseIterable {
  /// The unit's name, such as `kilometers per hour`.
  case long
  /// The shortest form, such as `km/h` beside the number.
  case narrow
  /// An abbreviation, such as `km/h`.
  case short
}

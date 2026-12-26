/// The resolved slots of an Intl.DurationFormat that
/// PartitionDurationFormatPattern writes a duration by.
public struct DurationFormatOptions: Hashable, Sendable {
  /// The locale whose data is used, a language tag without extensions.
  public var locale: String
  public var numberingSystem: String
  public var style: DurationFormatStyle
  /// Each unit's style and display; a unit left out is short and shown
  /// when it is not zero.
  public var units: [DurationUnit: DurationUnitOptions]
  /// How many digits a fraction of a second has, or nil for as many as it
  /// needs, up to nine.
  public var fractionalDigits: Int?

  public init(
    locale: String, numberingSystem: String, style: DurationFormatStyle,
    units: [DurationUnit: DurationUnitOptions], fractionalDigits: Int? = nil
  ) {
    self.locale = locale
    self.numberingSystem = numberingSystem
    self.style = style
    self.units = units
    self.fractionalDigits = fractionalDigits
  }

  /// A unit's style and display.
  func options(of unit: DurationUnit) -> DurationUnitOptions {
    units[unit] ?? DurationUnitOptions(style: .short, display: .auto)
  }
}

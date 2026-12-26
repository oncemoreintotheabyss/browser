/// A unit of a duration, in the order of ECMA-402's Table 22 of
/// Intl.DurationFormat's units, each raw value the unit's option.
public enum DurationUnit: String, Hashable, Sendable, CaseIterable {
  case years
  case months
  case weeks
  case days
  case hours
  case minutes
  case seconds
  case milliseconds
  case microseconds
  case nanoseconds

  /// The unit's name for Intl.NumberFormat, such as `hour`.
  public var singular: String { String(rawValue.dropLast()) }

  /// The option that says when the unit is written, such as `hoursDisplay`.
  public var displayOption: String { rawValue + "Display" }

  /// The styles the unit's option allows.
  public var styles: [DurationUnitStyle] {
    switch self {
    case .years, .months, .weeks, .days: [.long, .short, .narrow]
    case .hours, .minutes, .seconds: [.long, .short, .narrow, .numeric, .twoDigit]
    case .milliseconds, .microseconds, .nanoseconds: [.long, .short, .narrow, .numeric]
    }
  }

  /// Whether the unit is a fraction of a second: IsFractionalSecondUnitName.
  public var isFractionOfASecond: Bool {
    self == .milliseconds || self == .microseconds || self == .nanoseconds
  }

  /// The unit's style under the `digital` style, where its option is
  /// undefined.
  var digitalBase: DurationUnitStyle {
    switch self {
    case .years, .months, .weeks, .days: .short
    default: .numeric
    }
  }

  /// Steps 2 to 4 of GetDurationUnitOptions: the unit's style, given its
  /// option, the duration's style, and the style of the unit before it
  /// (nil for the first), and the default of its display option.
  ///
  /// ECMA-402: <https://tc39.es/ecma402/#sec-getdurationunitoptions>
  public func style(
    given: DurationUnitStyle?, baseStyle: DurationFormatStyle, previous: DurationUnitStyle?
  ) -> (style: DurationUnitStyle, displayDefault: DurationUnitDisplay) {
    var style = given ?? .short
    var displayDefault = DurationUnitDisplay.always
    if given == nil {
      if baseStyle == .digital {
        style = digitalBase
        if !(self == .hours || self == .minutes || self == .seconds) { displayDefault = .auto }
      } else if previous == .fractional || previous?.isNumeric == true {
        style = .numeric
        if !(self == .minutes || self == .seconds) { displayDefault = .auto }
      } else {
        style = DurationUnitStyle(rawValue: baseStyle.rawValue) ?? .short
        displayDefault = .auto
      }
    }
    if style == .numeric && isFractionOfASecond {
      style = .fractional
      displayDefault = .auto
    }
    return (style, displayDefault)
  }

  /// Steps 7 to 9 of GetDurationUnitOptions: the unit's options, or nil
  /// where ValidateDurationUnitStyle throws a RangeError.
  public func options(
    style: DurationUnitStyle, display: DurationUnitDisplay, previous: DurationUnitStyle?,
    twoDigitHours: Bool
  ) -> DurationUnitOptions? {
    if display == .always && style == .fractional { return nil }
    if previous == .fractional && style != .fractional { return nil }
    if previous?.isNumeric == true && !(style == .fractional || style.isNumeric) { return nil }
    var resolved = style
    if self == .hours && twoDigitHours { resolved = .twoDigit }
    if (self == .minutes || self == .seconds) && previous?.isNumeric == true {
      resolved = .twoDigit
    }
    return DurationUnitOptions(style: resolved, display: display)
  }
}

/// A unit's slots of an Intl.DurationFormat: its style and display.
public struct DurationUnitOptions: Hashable, Sendable {
  public var style: DurationUnitStyle
  public var display: DurationUnitDisplay

  public init(style: DurationUnitStyle, display: DurationUnitDisplay) {
    self.style = style
    self.display = display
  }
}

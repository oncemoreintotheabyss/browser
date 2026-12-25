/// The resolved slots of an Intl.DateTimeFormat that choose its pattern and
/// write a time by it.
public struct DateTimeFormatOptions: Hashable, Sendable {
  /// The data locale, without a Unicode extension.
  public var locale: String
  /// A calendar by its BCP 47 name, such as `gregory`.
  public var calendar: String
  public var numberingSystem: String
  /// An IANA time zone name, or an offset such as `+05:30`.
  public var timeZone: String
  /// `h11`, `h12`, `h23`, or `h24`, or nil for the locale's own.
  public var hourCycle: String?
  /// The components asked for, where there are no styles.
  public var components: DateTimeComponents
  public var dateStyle: DateTimeStyle?
  public var timeStyle: DateTimeStyle?

  public init(
    locale: String, calendar: String, numberingSystem: String, timeZone: String,
    hourCycle: String?, components: DateTimeComponents, dateStyle: DateTimeStyle? = nil,
    timeStyle: DateTimeStyle? = nil
  ) {
    self.locale = locale
    self.calendar = calendar
    self.numberingSystem = numberingSystem
    self.timeZone = timeZone
    self.hourCycle = hourCycle
    self.components = components
    self.dateStyle = dateStyle
    self.timeStyle = timeStyle
  }

  /// The locale Foundation formats by: the data locale with the calendar
  /// and numbering system as ICU keywords, since Foundation drops a `nu`
  /// keyword of `latn` from a Unicode extension.
  var foundationIdentifier: String {
    "\(locale)@calendar=\(calendar);numbers=\(numberingSystem)"
  }
}

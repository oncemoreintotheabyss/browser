/// A unit of time Intl.RelativeTimeFormat writes an amount of.
public enum RelativeTimeUnit: String, Hashable, Sendable, CaseIterable {
  case day
  case hour
  case minute
  case month
  case quarter
  case second
  case week
  case year

  /// SingularRelativeTimeUnit ( unit ): a unit by its singular or plural
  /// name, or nil for anything else.
  ///
  /// ECMA-402 section 18.5.1: <https://tc39.es/ecma402/#sec-singularrelativetimeunit>
  public init?(singularOrPlural name: String) {
    let singular = name.hasSuffix("s") ? String(name.dropLast()) : name
    self.init(rawValue: singular)
  }
}

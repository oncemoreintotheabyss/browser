/// Whether a relative time may be a phrase such as "yesterday":
/// Intl.RelativeTimeFormat's `numeric` option.
public enum RelativeTimeFormatNumeric: String, Hashable, Sendable, CaseIterable {
  /// Always a number: "1 day ago".
  case always
  /// A phrase where the locale has one: "yesterday".
  case auto
}

/// How long a relative time's words are: Intl.RelativeTimeFormat's `style`
/// option.
public enum RelativeTimeFormatStyle: String, Hashable, Sendable, CaseIterable {
  case long
  case narrow
  case short

  /// The suffix CLDR's date field names give the style.
  var fieldSuffix: String {
    switch self {
    case .long: ""
    case .narrow: "-narrow"
    case .short: "-short"
    }
  }
}

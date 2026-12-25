/// How long a list's connecting words are: Intl.ListFormat's `style`
/// option.
public enum ListFormatStyle: String, Hashable, Sendable, CaseIterable {
  case long
  case narrow
  case short

  /// The suffix CLDR's list pattern names give the style.
  var patternSuffix: String {
    switch self {
    case .long: ""
    case .narrow: "-narrow"
    case .short: "-short"
    }
  }
}

import Foundation

/// How much of a date or a time Intl.DateTimeFormat shows: the `dateStyle`
/// and `timeStyle` options.
public enum DateTimeStyle: String, Hashable, Sendable, CaseIterable {
  case full
  case long
  case medium
  case short

  /// Foundation's style of the same name.
  var formatterStyle: DateFormatter.Style {
    switch self {
    case .full: .full
    case .long: .long
    case .medium: .medium
    case .short: .short
    }
  }
}

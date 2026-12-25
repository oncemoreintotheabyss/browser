import Foundation

/// Which differences between strings make them unequal: Intl.Collator's
/// `sensitivity` option.
public enum CollatorSensitivity: String, Hashable, Sendable, CaseIterable {
  /// Base letters only: `a ≠ b`, `a = á`, `a = A`.
  case base
  /// Base letters and accents: `a ≠ á`, `a = A`.
  case accent
  /// Base letters and case: `a = á`, `a ≠ A`.
  case `case`
  /// Every difference: `a ≠ á`, `a ≠ A`.
  case variant

  /// The comparison options that leave out what this sensitivity ignores.
  var compareOptions: String.CompareOptions {
    switch self {
    case .base: [.caseInsensitive, .diacriticInsensitive]
    case .accent: .caseInsensitive
    case .case: .diacriticInsensitive
    case .variant: []
    }
  }
}

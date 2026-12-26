/// The two fonts an article can be set in.
public enum ReaderFont: Hashable, Sendable {
  case sansSerif
  case serif

  /// The value of CSS `font-family`: the system's own fonts, by their generic names.
  var family: String {
    switch self {
    case .sansSerif: "system-ui, sans-serif"
    case .serif: "ui-serif, Georgia, serif"
    }
  }
}

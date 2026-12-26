import BrowserData
import ReaderMode

extension ReaderFont {
  /// The font Settings names.
  init(_ font: ReaderSettings.Font) {
    switch font {
    case .sansSerif: self = .sansSerif
    case .serif: self = .serif
    }
  }
}

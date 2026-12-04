import SwiftUI

extension View {
  /// Makes a text field fit for typing addresses: no autocorrection, and on
  /// iOS no automatic capital letters, with a Go key to submit.
  func addressInputTraits() -> some View {
    #if os(iOS)
      autocorrectionDisabled()
        .textInputAutocapitalization(.never)
        .submitLabel(.go)
    #else
      autocorrectionDisabled()
    #endif
  }
}

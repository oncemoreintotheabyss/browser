#if os(macOS)
  import SwiftUI

  /// The ring around the address field while it has the focus. The field is
  /// plain inside the address capsule's glass, and a plain text field draws
  /// no ring of its own. Like the system's ring, it shows only in the key
  /// window.
  struct AddressFocusRing: View {
    let isFocused: Bool

    @Environment(\.controlActiveState) private var controlActiveState

    var body: some View {
      Capsule()
        .strokeBorder(Color.accentColor.opacity(0.5), lineWidth: 3)
        // Taller than the text, still inside the capsule.
        .padding(.vertical, -4)
        .opacity(isShown ? 1 : 0)
        .allowsHitTesting(false)
    }

    private var isShown: Bool {
      isFocused && controlActiveState == .key
    }
  }
#endif

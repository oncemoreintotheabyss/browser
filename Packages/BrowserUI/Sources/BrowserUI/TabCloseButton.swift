import SwiftUI

/// The button that closes a tab in the tabs drawer: a light ✕ in a dark
/// circle in light mode, and the other way around in dark mode. The circle is
/// fainter until the pointer is over it.
struct TabCloseButton: View {
  /// The circle's width and height.
  var size: CGFloat = 20

  let action: () -> Void

  @State private var isHovering = false

  var body: some View {
    Button(action: action) {
      Image(systemName: "xmark.circle.fill")
        .resizable()
        .frame(width: size, height: size)
        .contentShape(.circle)
    }
    .buttonStyle(.plain)
    .symbolRenderingMode(.palette)
    .foregroundStyle(.background, isHovering ? Color.primary : Color.secondary)
    .onHover { isHovering = $0 }
    .accessibilityLabel("Close Tab")
    .help("Close Tab")
  }
}

import SwiftUI

/// The button that closes a tab in the tabs drawer: an ✕ in a circle,
/// set over the tab's corner.
struct TabCloseButton: View {
  let action: () -> Void

  var body: some View {
    Button("Close Tab", systemImage: "xmark.circle.fill", action: action)
      .labelStyle(.iconOnly)
      .buttonStyle(.plain)
      .symbolRenderingMode(.palette)
      .foregroundStyle(.secondary, .regularMaterial)
      .font(.body)
      .help("Close Tab")
  }
}

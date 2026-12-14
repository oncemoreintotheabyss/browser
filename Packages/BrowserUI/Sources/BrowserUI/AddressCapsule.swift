import SwiftUI

/// Back, forward, the address bar, reload, and new tab, in one Liquid Glass
/// capsule floating over the bottom of the page.
struct AddressCapsule: View {
  let tab: BrowserTabViewModel
  let window: BrowserWindowViewModel

  /// As tall as a toolbar's glass capsule.
  static let height: CGFloat = 36

  var body: some View {
    // Slot widths and icon size measured from the sketch's toolbar.
    HStack(spacing: 0) {
      Button("Back", systemImage: "chevron.backward", action: tab.goBack)
        .frame(width: 37)
        .disabled(!tab.canGoBack)
      Button("Forward", systemImage: "chevron.forward", action: tab.goForward)
        .frame(width: 36)
        .disabled(!tab.canGoForward)
      AddressBar(viewModel: tab)
        // The capsule's icon size is for the buttons; the address keeps the
        // system's.
        .font(.body)
        .padding(.leading, 4)
      ReloadButton(viewModel: tab)
        .frame(width: 36)
      // A plain button: a new tab from here is always on the default engine.
      Button("New Tab", systemImage: "plus") {
        window.openTab()
      }
      .frame(minWidth: 34)
    }
    .labelStyle(.iconOnly)
    .buttonStyle(.borderless)
    .font(.system(size: 18))
    .padding(.trailing, 3)
    .frame(height: Self.height)
    .glassEffect(in: .capsule)
  }
}

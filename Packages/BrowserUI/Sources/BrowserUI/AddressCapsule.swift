import SwiftUI

/// Back, forward, the address bar, reload, and new tab, in one Liquid Glass
/// capsule floating over the bottom of the page.
struct AddressCapsule: View {
  let tab: BrowserTabViewModel
  let window: BrowserWindowViewModel

  /// As tall as a toolbar's glass capsule.
  static let height: CGFloat = 36

  // Slot widths measured from the sketch's toolbar.
  private static let backWidth: CGFloat = 37
  private static let forwardWidth: CGFloat = 36
  private static let addressLeadingPadding: CGFloat = 4
  private static let reloadWidth: CGFloat = 36
  private static let newTabWidth: CGFloat = 34
  private static let trailingPadding: CGFloat = 3

  /// The narrowest the capsule gets: its buttons, and the address bar at its
  /// narrowest.
  static let minimumWidth =
    backWidth + forwardWidth + addressLeadingPadding + AddressBar.minimumWidth
    + reloadWidth + newTabWidth + trailingPadding

  var body: some View {
    // Icon size measured from the sketch's toolbar.
    HStack(spacing: 0) {
      Button("Back", systemImage: "chevron.backward", action: tab.goBack)
        .frame(width: Self.backWidth)
        .disabled(!tab.canGoBack)
      Button("Forward", systemImage: "chevron.forward", action: tab.goForward)
        .frame(width: Self.forwardWidth)
        .disabled(!tab.canGoForward)
      AddressBar(viewModel: tab)
        // The capsule's icon size is for the buttons; the address keeps the
        // system's.
        .font(.body)
        .padding(.leading, Self.addressLeadingPadding)
      ReloadButton(viewModel: tab)
        .frame(width: Self.reloadWidth)
      // A plain button: a new tab from here is always on the default engine.
      Button("New Tab", systemImage: "plus") {
        window.openTab()
      }
      .frame(minWidth: Self.newTabWidth)
    }
    .labelStyle(.iconOnly)
    .buttonStyle(.borderless)
    .font(.system(size: 18))
    .padding(.trailing, Self.trailingPadding)
    .frame(height: Self.height)
    .glassEffect(in: .capsule)
  }
}

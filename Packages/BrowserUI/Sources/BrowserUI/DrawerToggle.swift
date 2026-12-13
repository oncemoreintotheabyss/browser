import SwiftUI

/// A button that slides a drawer in and out, in the window's bottom corner
/// on that drawer's side, level with the address capsule: a glass circle as
/// tall as the capsule.
struct DrawerToggle: View {
  let drawer: Drawer
  let edge: HorizontalEdge
  let drawers: WindowDrawers

  var body: some View {
    Button(title, systemImage: symbol) {
      drawers.toggle(drawer)
    }
    .labelStyle(.iconOnly)
    .buttonStyle(.borderless)
    .font(.system(size: 15))
    .frame(width: WindowDrawers.toggleSize, height: WindowDrawers.toggleSize)
    .glassEffect(in: .circle)
  }

  private var title: String {
    drawers.isOpen(drawer) ? "Hide \(drawer.title)" : "Show \(drawer.title)"
  }

  /// The symbol follows the side, not the drawer.
  private var symbol: String {
    switch edge {
    case .leading: "sidebar.left"
    case .trailing: "sidebar.right"
    }
  }
}

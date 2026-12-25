import BrowserData
import SwiftUI

/// The page actions Settings shows, stacked down a narrow drawer beside the
/// page, each group apart from the next.
struct ActionsDrawer: View {
  let actions: PageActions
  let settings: DrawerSettings

  var body: some View {
    let groups = WindowDrawers.shownActionGroups(for: settings)
    VStack(spacing: 4) {
      ForEach(groups.indices, id: \.self) { index in
        if index > 0 {
          Divider()
            .frame(width: 24)
            .padding(.vertical, 4)
        }
        ForEach(groups[index], content: button)
      }
    }
    .padding(.vertical, 8)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
  }

  /// A button that switches `action` on and off, its symbol filled when on.
  private func button(_ action: PageAction) -> some View {
    let isOn = actions.isOn(action)
    let coloring = isOn ? settings.selectedActionColoring : settings.unselectedActionColoring
    let color = coloring.color(for: action)
    return Button {
      Task { await actions.toggle(action) }
    } label: {
      Image(systemName: isOn ? action.filledSymbol : action.symbol)
        // An action with no color of its own keeps the symbol's colors.
        .symbolRenderingMode(color == nil ? .multicolor : .monochrome)
        .foregroundStyle(color.map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
        .font(.system(size: 18))
        .frame(width: 36, height: 36)
        .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .disabled(!actions.isAvailable(action))
    .help(action.title)
    .accessibilityLabel(action.title)
    .accessibilityAddTraits(isOn ? .isSelected : [])
  }
}

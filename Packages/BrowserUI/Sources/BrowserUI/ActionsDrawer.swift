import SwiftUI

/// The page actions, stacked down a narrow drawer beside the page, each
/// group apart from the next.
struct ActionsDrawer: View {
  let drawers: WindowDrawers

  var body: some View {
    let groups = PageAction.groups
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
    let isOn = drawers.isOn(action)
    return Button {
      drawers.toggle(action)
    } label: {
      Image(systemName: isOn ? action.filledSymbol : action.symbol)
        // An action with no color of its own keeps the symbol's colors.
        .symbolRenderingMode(action.color == nil ? .multicolor : .monochrome)
        .foregroundStyle(action.color.map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
        .font(.system(size: 18))
        .frame(width: 36, height: 36)
        .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .help(action.rawValue)
    .accessibilityLabel(action.rawValue)
    .accessibilityAddTraits(isOn ? .isSelected : [])
  }
}

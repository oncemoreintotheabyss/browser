import SwiftUI

/// Switches the tabs drawer's layout, like pagination: the current layout
/// between back and forward arrows, with as many neighbors on each side as
/// the drawer's width has room for (``LayoutPagination``).
struct TabsLayoutSwitcher: View {
  let drawers: WindowDrawers

  /// The layouts to switch between, in order.
  let layouts: [TabsLayout]

  private static let iconWidth: CGFloat = 20
  private static let arrowWidth: CGFloat = 10

  var body: some View {
    // The widest row that fits, down to the current layout alone.
    ViewThatFits(in: .horizontal) {
      row(radius: 3)
      row(radius: 2)
      row(radius: 1)
      row(radius: 0)
    }
  }

  private var pagination: LayoutPagination {
    LayoutPagination(layouts: layouts, current: drawers.tabsLayout)
  }

  private func row(radius: Int) -> some View {
    HStack(spacing: 0) {
      arrow(by: -1)
      ForEach(pagination.shown(radius: radius)) { layout in
        icon(layout)
      }
      arrow(by: 1)
    }
    .fixedSize()
  }

  private func icon(_ layout: TabsLayout) -> some View {
    let isCurrent = layout == drawers.tabsLayout
    return Button {
      drawers.tabsLayout = layout
    } label: {
      Image(systemName: layout.symbol)
        .font(.system(size: 12))
        .foregroundStyle(isCurrent ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
        .frame(width: Self.iconWidth, height: Self.iconWidth)
        .background(
          isCurrent ? AnyShapeStyle(.selection) : AnyShapeStyle(.clear), in: .rect(cornerRadius: 4)
        )
        .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .help(layout.rawValue)
    .accessibilityLabel(layout.rawValue)
    .accessibilityAddTraits(isCurrent ? .isSelected : [])
  }

  /// Steps `offset` layouts along; disabled at either end.
  private func arrow(by offset: Int) -> some View {
    let target = pagination.layout(steppedBy: offset)
    let title = offset < 0 ? "Previous Layout" : "Next Layout"
    return Button {
      if let target {
        drawers.tabsLayout = target
      }
    } label: {
      Image(systemName: offset < 0 ? "chevron.left" : "chevron.right")
        .font(.system(size: 9, weight: .semibold))
        .frame(width: Self.arrowWidth, height: Self.iconWidth)
        .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .foregroundStyle(.secondary)
    .disabled(target == nil)
    .help(title)
    .accessibilityLabel(title)
  }
}

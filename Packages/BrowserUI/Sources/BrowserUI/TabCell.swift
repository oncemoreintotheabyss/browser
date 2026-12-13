import SwiftUI

/// One tab in the tabs drawer, drawn as the drawer's layout says. The
/// selected tab is highlighted and the others are dimmed.
struct TabCell: View {
  let tab: BrowserTabViewModel
  let layout: TabsLayout
  let isSelected: Bool

  /// Whether the cell names the engine that renders the tab: only when the
  /// window offers a choice and the tab is off the default engine.
  let showsEngineName: Bool

  var body: some View {
    content
      .opacity(isSelected ? 1 : 0.5)
      .contentShape(.rect)
      .help(tab.title)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(tab.title)
      .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
  }

  @ViewBuilder private var content: some View {
    switch layout {
    case .compactIcon:
      icon(size: 16)
        .frame(width: 32, height: 32)
        .background(selection, in: .rect(cornerRadius: 6))
    case .largeIcon:
      icon(size: 32)
        .frame(width: 52, height: 52)
        .background(selection, in: .rect(cornerRadius: 10))
    case .iconAndTitle:
      iconAndTitle
    case .portrait, .portraitWithTitle:
      snapshot(aspectRatio: 3 / 4)
    case .landscape, .landscapeWithTitle:
      snapshot(aspectRatio: 4 / 3)
    }
  }

  private var iconAndTitle: some View {
    HStack(spacing: 8) {
      icon(size: 16)
      Text(tab.title)
        .lineLimit(1)
        .truncationMode(.tail)
      Spacer(minLength: 0)
      if showsEngineName {
        Text(tab.engineName)
          .font(.caption2)
          .foregroundStyle(.secondary)
          .lineLimit(1)
      }
    }
    .padding(.horizontal, 8)
    .frame(height: 28)
    .background(selection, in: .rect(cornerRadius: 6))
  }

  /// The highlight behind the selected tab.
  private var selection: some ShapeStyle {
    isSelected ? AnyShapeStyle(.selection) : AnyShapeStyle(.clear)
  }

  private func icon(size: CGFloat) -> some View {
    SiteIconView(url: tab.pageURL, size: size)
      .clipShape(.rect(cornerRadius: size / 5))
  }

  /// The place of the page's snapshot, with the site's icon standing in
  /// until pages can be snapshotted (issue 1058). Not offered yet.
  private func snapshot(aspectRatio: CGFloat) -> some View {
    Color.secondary.opacity(0.15)
      .aspectRatio(aspectRatio, contentMode: .fit)
      .overlay { icon(size: 32) }
      .clipShape(.rect(cornerRadius: 8))
      .overlay {
        RoundedRectangle(cornerRadius: 8)
          .strokeBorder(
            isSelected ? Color.accentColor : Color.secondary.opacity(0.3),
            lineWidth: isSelected ? 3 : 1
          )
      }
  }
}

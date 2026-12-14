import BrowserData
import SwiftUI

/// One tab in the tabs drawer, drawn as the drawer's layout says. The
/// selected tab is highlighted, and the others are dimmed when Settings
/// says so. While the pointer is over it, a button closes it.
struct TabCell: View {
  let tab: BrowserTabViewModel
  let layout: TabsLayout
  let isSelected: Bool

  /// Whether the cell names the engine that renders the tab: only when the
  /// window offers a choice and the tab is off the default engine.
  let showsEngineName: Bool

  let settings: DrawerSettings
  let close: () -> Void

  @State private var isHovering = false

  var body: some View {
    content
      .opacity(isSelected || !settings.dimsOtherTabs ? 1 : 0.5)
      .contentShape(.rect)
      .help(tab.title)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(tab.title)
      .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
      .accessibilityAction(named: "Close Tab", close)
      // Outside the cell's accessibility element, so the button stays a
      // button of its own.
      .overlay(alignment: closeButtonAlignment) {
        if isHovering {
          TabCloseButton(action: close)
            .padding(closeButtonInset)
        }
      }
      .onHover { isHovering = $0 }
      // A fresh snapshot each time the page finishes loading, while the
      // layout shows them.
      .task(id: [tab.isLoading, layout.showsSnapshots]) {
        guard layout.showsSnapshots, !tab.isLoading else { return }
        await tab.refreshSnapshot()
      }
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
    case .portrait:
      TabThumbnail(
        tab: tab, aspectRatio: 3 / 4, isSelected: isSelected, style: style, isBadged: true)
    case .landscape:
      TabThumbnail(
        tab: tab, aspectRatio: 4 / 3, isSelected: isSelected, style: style, isBadged: true)
    case .portraitWithTitle:
      titled(TabThumbnail(tab: tab, aspectRatio: 3 / 4, isSelected: isSelected, style: style))
    case .landscapeWithTitle:
      titled(TabThumbnail(tab: tab, aspectRatio: 4 / 3, isSelected: isSelected, style: style))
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

  /// `thumbnail` with the tab's icon and title below it, the title cut off
  /// at the end.
  private func titled(_ thumbnail: TabThumbnail) -> some View {
    VStack(spacing: 4) {
      thumbnail
      HStack(spacing: 6) {
        icon(size: 14)
        Text(tab.title)
          .font(.caption)
          .lineLimit(1)
          .truncationMode(.tail)
        Spacer(minLength: 0)
      }
      .padding(.horizontal, 2)
    }
  }

  /// Where the close button sits: at the end of a row, else over the top
  /// leading corner.
  private var closeButtonAlignment: Alignment {
    layout == .iconAndTitle ? .trailing : .topLeading
  }

  /// How far the close button sits in from the cell's edge: inside a row,
  /// half over the corner of an icon or a snapshot.
  private var closeButtonInset: EdgeInsets {
    layout == .iconAndTitle
      ? EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 6)
      : EdgeInsets(top: -6, leading: -6, bottom: 0, trailing: 0)
  }

  /// How this tab's snapshot is drawn, as Settings says for the selected
  /// tab or the others.
  private var style: ThumbnailStyle {
    isSelected ? settings.currentThumbnails : settings.otherThumbnails
  }

  /// The highlight behind the selected tab.
  private var selection: some ShapeStyle {
    isSelected ? AnyShapeStyle(.selection) : AnyShapeStyle(.clear)
  }

  private func icon(size: CGFloat) -> some View {
    SiteIconView(url: tab.pageURL, size: size)
      .clipShape(.rect(cornerRadius: size / 5))
  }
}

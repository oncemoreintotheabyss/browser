import SwiftUI

/// One tab in the tab bar: its site's icon, its title, which engine renders it when there is
/// a choice, and a button to close it. Pressing the title selects the tab.
struct TabBarItem: View {
  let tab: BrowserTabViewModel
  let isSelected: Bool
  let showsEngineName: Bool
  let select: () -> Void
  let close: () -> Void

  var body: some View {
    HStack(spacing: 4) {
      Button(action: select) {
        HStack(spacing: 6) {
          SiteIconView(url: tab.pageURL, hasFailed: tab.navigationFailure != nil)
          Text(tab.title)
            .lineLimit(1)
            .truncationMode(.tail)
          if showsEngineName {
            Text(tab.engineName)
              .font(.caption2)
              .foregroundStyle(.secondary)
              .lineLimit(1)
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
      }
      .buttonStyle(.plain)
      .accessibilityAddTraits(isSelected ? .isSelected : [])
      Button("Close Tab", systemImage: "xmark", action: close)
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
        .font(.caption)
    }
    .padding(.leading, 12)
    .padding(.trailing, 8)
    .padding(.vertical, 6)
    .frame(minWidth: 120, idealWidth: 200, maxWidth: 240)
    .background(.quaternary.opacity(isSelected ? 1 : 0), in: .capsule)
  }
}

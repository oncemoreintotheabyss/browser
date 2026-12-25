import BrowserData
import SwiftUI

/// The top of a tab's page, cropped to `aspectRatio`, with its site's icon
/// in a corner when badged, and its engine in the opposite one when asked.
/// The icon stands in until the first snapshot. A flagged page is hidden.
/// The selected tab has an accent border.
struct TabThumbnail: View {
  let tab: BrowserTabViewModel
  let aspectRatio: CGFloat
  let isSelected: Bool
  let style: ThumbnailStyle
  let showsEngineName: Bool
  var isBadged = false

  var body: some View {
    let grayscale = style == .grayscale ? 1.0 : 0
    Color.secondary.opacity(0.15)
      .aspectRatio(aspectRatio, contentMode: .fit)
      .overlay(alignment: .top) {
        if tab.isSnapshotCovered {
          CoveredPagePicture(snapshot: tab.snapshot)
            .grayscale(grayscale)
        } else if let snapshot = tab.snapshot {
          Image(decorative: snapshot, scale: 1)
            .resizable()
            .scaledToFill()
            .grayscale(grayscale)
        } else {
          icon(size: 32)
            .frame(maxHeight: .infinity)
            .grayscale(grayscale)
        }
      }
      .clipShape(.rect(cornerRadius: 8))
      .overlay(alignment: .bottomLeading) {
        if isBadged, tab.snapshot != nil {
          badge(icon(size: 16))
            // Matches the snapshot it sits on.
            .grayscale(grayscale)
        }
      }
      .overlay(alignment: .bottomTrailing) {
        if showsEngineName {
          badge(EngineMark(engineName: tab.engineName))
        }
      }
      .overlay {
        RoundedRectangle(cornerRadius: 8)
          .strokeBorder(
            isSelected ? Color.accentColor : Color.secondary.opacity(0.3),
            lineWidth: isSelected ? 3 : 1
          )
      }
  }

  /// `content` on a small panel of its own, set in from the corner.
  private func badge(_ content: some View) -> some View {
    content
      .padding(4)
      .background(.regularMaterial, in: .rect(cornerRadius: 6))
      .padding(6)
  }

  private func icon(size: CGFloat) -> some View {
    SiteIconView(url: tab.pageURL, hasFailed: tab.navigationFailure != nil, size: size)
      .clipShape(.rect(cornerRadius: size / 5))
  }
}

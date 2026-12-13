import BrowserData
import SwiftUI

/// The top of a tab's page, cropped to `aspectRatio`, with its site's icon
/// in a corner when badged. The icon stands in until the first snapshot.
/// The selected tab has an accent border.
struct TabThumbnail: View {
  let tab: BrowserTabViewModel
  let aspectRatio: CGFloat
  let isSelected: Bool
  let style: ThumbnailStyle
  var isBadged = false

  var body: some View {
    let grayscale = style == .grayscale ? 1.0 : 0
    Color.secondary.opacity(0.15)
      .aspectRatio(aspectRatio, contentMode: .fit)
      .overlay(alignment: .top) {
        if let snapshot = tab.snapshot {
          Image(decorative: snapshot, scale: 1)
            .resizable()
            .scaledToFill()
            .grayscale(grayscale)
        } else {
          icon(size: 32)
            .frame(maxHeight: .infinity)
        }
      }
      .clipShape(.rect(cornerRadius: 8))
      .overlay(alignment: .bottomLeading) {
        if isBadged, tab.snapshot != nil {
          icon(size: 16)
            // Matches the snapshot it sits on.
            .grayscale(grayscale)
            .padding(4)
            .background(.regularMaterial, in: .rect(cornerRadius: 6))
            .padding(6)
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

  private func icon(size: CGFloat) -> some View {
    SiteIconView(url: tab.pageURL, size: size)
      .clipShape(.rect(cornerRadius: size / 5))
  }
}

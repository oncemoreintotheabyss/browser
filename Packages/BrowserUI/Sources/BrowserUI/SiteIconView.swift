import SwiftUI

/// A site's icon at the size of a line of text, or a globe while the site
/// has none. Loads a saved icon for the site when it appears.
struct SiteIconView: View {
  let url: URL?

  @Environment(SiteIcons.self) private var siteIcons: SiteIcons?

  var body: some View {
    Group {
      if let url, let image = siteIcons?.image(forPageAt: url) {
        Image(decorative: image, scale: 1)
          .resizable()
          .interpolation(.high)
          .scaledToFit()
      } else {
        Image(systemName: "globe")
          .foregroundStyle(.secondary)
      }
    }
    .frame(width: 16, height: 16)
    .task(id: url) {
      guard let url else { return }

      await siteIcons?.load(forPageAt: url)
    }
  }
}

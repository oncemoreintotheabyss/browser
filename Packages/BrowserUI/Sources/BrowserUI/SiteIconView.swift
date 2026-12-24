import SwiftUI

/// A site's icon, at the size of a line of text unless asked for another,
/// or its domain's first letter while the site has none. Loads a saved icon for the site when
/// it appears.
struct SiteIconView: View {
  let url: URL?

  /// Whether the page failed to load, which has a placeholder of its own.
  var hasFailed = false

  /// The icon's width and height, in points.
  var size: CGFloat = 16

  @Environment(SiteIcons.self) private var siteIcons: SiteIcons?

  var body: some View {
    Group {
      if let url, let image = siteIcons?.image(forPageAt: url) {
        Image(decorative: image, scale: 1)
          .resizable()
          .interpolation(.high)
          .scaledToFit()
      } else {
        Image(systemName: SitePlaceholderSymbol(url: url, hasFailed: hasFailed).name)
          .resizable()
          .scaledToFit()
          .foregroundStyle(.secondary)
      }
    }
    .frame(width: size, height: size)
    .task(id: url) {
      guard let url else { return }

      await siteIcons?.load(forPageAt: url)
    }
  }
}

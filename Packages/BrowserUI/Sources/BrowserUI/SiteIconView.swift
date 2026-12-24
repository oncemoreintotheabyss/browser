import SwiftUI

/// A site's icon, at the size of a line of text unless asked for another,
/// or a placeholder while the site has none. Loads a saved icon for the site
/// when it appears.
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
        SitePlaceholderView(
          placeholder: SitePlaceholder(url: url, hasFailed: hasFailed), size: size)
      }
    }
    .frame(width: size, height: size)
    .task(id: url) {
      guard let url else { return }

      await siteIcons?.load(forPageAt: url)
    }
  }
}

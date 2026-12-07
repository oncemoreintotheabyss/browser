import BrowserData
import CoreGraphics
import EngineInterface
import Foundation
import Observation

/// Site icons ready to draw, one per site (host), shared by every window:
/// the tabs keep the icons their pages fetch, and the bookmarks and history
/// lists load the ones saved before.
///
/// A store that fails is ignored: an icon is not worth an error.
@MainActor
@Observable
final class SiteIcons {
  private var images: [String: CGImage] = [:]
  @ObservationIgnored private var looked: Set<String> = []
  private let store: any IconStore

  init(store: any IconStore) {
    self.store = store
  }

  /// The icon of the site `url` is on, if one has been kept or loaded.
  func image(forPageAt url: URL) -> CGImage? {
    Self.key(for: url).flatMap { images[$0] }
  }

  /// Shows `icon` for the site `url` is on, and saves it unless the page is
  /// in a window that keeps nothing.
  func keep(_ icon: PageIcon, forPageAt url: URL, saving: Bool) async {
    guard let key = Self.key(for: url), let image = SiteIconDecoder.image(from: icon.data) else {
      return
    }

    images[key] = image
    looked.insert(key)
    if saving {
      try? await store.saveIcon(icon.data, forPageAt: url)
    }
  }

  /// Loads the saved icon of the site `url` is on, once per site.
  func load(forPageAt url: URL) async {
    guard let key = Self.key(for: url), !looked.contains(key) else { return }

    looked.insert(key)
    guard let data = try? await store.icon(forPageAt: url),
      let image = SiteIconDecoder.image(from: data)
    else { return }

    images[key] = images[key] ?? image
  }

  private static func key(for url: URL) -> String? {
    url.host()?.lowercased()
  }
}

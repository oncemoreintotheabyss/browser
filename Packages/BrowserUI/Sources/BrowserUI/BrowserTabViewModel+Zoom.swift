import BrowserData
import EngineInterface
import Foundation

/// Page zoom, remembered per site: a page that moves to another site gets
/// that site's zoom, or its own size. While an article shows, zooming is of
/// articles instead: one size for all of them.
extension BrowserTabViewModel {
  func zoomIn() {
    setZoom(ZoomSteps.larger(than: zoom))
  }

  func zoomOut() {
    setZoom(ZoomSteps.smaller(than: zoom))
  }

  /// Back to the page's own size, forgetting the site's zoom, or to the
  /// size articles start at.
  func resetZoom() {
    setZoom(1)
  }

  /// The zoom of what shows.
  var zoom: Double {
    reader.article == nil ? page.zoom : reader.settings.zoom
  }

  private func setZoom(_ zoom: Double) {
    guard reader.article == nil else { return reader.setZoom(zoom) }

    page.zoom = zoom
    guard let zoomStore, savesZoom, let url = page.currentURL else { return }

    Task { try? await zoomStore.saveZoom(zoom, forPageAt: url) }
  }

  /// Follows the host of the page's address, whichever engine's page it
  /// is, and gives the page that site's remembered zoom when it changes.
  func watchZoom(in zoomStore: any ZoomStore) {
    zoomWatcher = Task { [weak self] in
      let hosts = Observations { [weak self] in
        self?.page.currentURL.flatMap { url in url.host().map { (url, $0.lowercased()) } }
      }
      var lastHost: String?
      for await site in hosts {
        guard let (url, host) = site, host != lastHost else { continue }

        lastHost = host
        let zoom = (try? await zoomStore.zoom(forPageAt: url)) ?? 1
        self?.page.zoom = zoom
      }
    }
  }
}

import BrowserData
import EngineInterface
import Foundation

/// Page zoom, remembered per site: a page that moves to another site gets
/// that site's zoom, or its own size.
extension BrowserTabViewModel {
  func zoomIn() {
    setZoom(ZoomSteps.larger(than: page.zoom))
  }

  func zoomOut() {
    setZoom(ZoomSteps.smaller(than: page.zoom))
  }

  /// Back to the page's own size, forgetting the site's zoom.
  func resetZoom() {
    setZoom(1)
  }

  var zoom: Double {
    page.zoom
  }

  private func setZoom(_ zoom: Double) {
    drawPage(at: zoom)
    guard let zoomStore, savesZoom, let url = page.currentURL else { return }

    Task { try? await zoomStore.saveZoom(zoom, forPageAt: url) }
  }

  /// Its article follows the page's zoom.
  private func drawPage(at zoom: Double) {
    page.zoom = zoom
    reader.article?.zoom = zoom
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
        self?.drawPage(at: zoom)
      }
    }
  }
}

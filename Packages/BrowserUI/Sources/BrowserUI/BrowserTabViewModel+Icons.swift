import EngineInterface
import Foundation

extension BrowserTabViewModel {
  /// Follows the page's icon, whichever engine's page it is, and hands
  /// each new one to `siteIcons` for the site the page is on.
  func watchIcons(keepingIn siteIcons: SiteIcons, saving: Bool) {
    iconWatcher = Task { [weak self] in
      let icons = Observations { [weak self] in
        self.flatMap { tab in tab.page.icon.map { (icon: $0, url: tab.page.currentURL) } }
      }
      var lastIcon: PageIcon?
      for await shown in icons {
        guard let shown, let url = shown.url, shown.icon != lastIcon else { continue }

        lastIcon = shown.icon
        await siteIcons.keep(shown.icon, forPageAt: url, saving: saving)
      }
    }
  }
}

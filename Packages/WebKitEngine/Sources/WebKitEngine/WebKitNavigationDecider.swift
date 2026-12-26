import EngineInterface
import Foundation
import WebKit

/// Turns navigations that are downloads into downloads: a link with a
/// `download` attribute, a response marked as an attachment, and a response
/// of a type WebKit cannot show. Hands followed links to the page's owner,
/// when it asks for them. The navigation itself is cancelled.
struct WebKitNavigationDecider: WebPage.NavigationDeciding {
  /// Where a download is handed, once the page that owns this decider is
  /// made.
  let downloads: WebKitDownloadStarter

  let links: WebKitLinkFollower

  func decidePolicy(
    for action: WebPage.NavigationAction,
    preferences: inout WebPage.NavigationPreferences
  ) async -> WKNavigationActionPolicy {
    guard action.shouldPerformDownload else { return links.takes(action) ? .cancel : .allow }

    downloads.start(action.request, contentDisposition: nil)
    return .cancel
  }

  func decidePolicy(for response: WebPage.NavigationResponse) async -> WKNavigationResponsePolicy {
    let disposition = (response.response as? HTTPURLResponse)?
      .value(forHTTPHeaderField: "Content-Disposition")
    let isDownload =
      !response.canShowMimeType || DownloadFilename.isAttachment(contentDisposition: disposition)
    guard isDownload, let url = response.response.url else { return .allow }

    downloads.start(URLRequest(url: url), contentDisposition: disposition)
    return .cancel
  }
}

import Foundation
import WebKit

/// Hands the links a person follows to the page's owner, when it asks for
/// them. Made before the page's `WebPage`, whose navigation decider needs
/// it, and told the handler afterwards.
@MainActor
final class WebKitLinkFollower {
  var followed: ((URL) -> Void)?

  /// The page the links are in. Its address is asked for here because an
  /// action for a place in the same document says its source is about:blank.
  weak var webPage: WebPage?

  /// Whether `action` is a link that was handed over, and so must not be
  /// followed here too.
  func takes(_ action: WebPage.NavigationAction) -> Bool {
    guard let followed, action.navigationType == .linkActivated, let url = action.request.url,
      !leadsWithinDocument(url)
    else { return false }

    followed(url)
    return true
  }

  /// Whether `url` is a place in the shown document.
  private func leadsWithinDocument(_ url: URL) -> Bool {
    guard let documentURL = webPage?.url, url.fragment() != nil else { return false }

    return url.withoutFragment == documentURL.withoutFragment
  }
}

extension URL {
  fileprivate var withoutFragment: Substring {
    absoluteString.prefix { $0 != "#" }
  }
}

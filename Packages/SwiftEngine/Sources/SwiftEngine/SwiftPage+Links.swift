import DisplayList
import Foundation
import WebURL

extension SwiftPage {
  /// Follows the link at `point`, in the page's coordinates, if there is one
  /// this page follows, or saves its target when it has a `download`
  /// attribute. The page's owner follows it instead when it asks to, unless it leads to a
  /// place in the shown document.
  func activateLink(at point: Point) {
    guard let link = followableLink(at: point) else { return }
    if let name = rendered?.downloadName(at: point) {
      return downloadLink(link, suggestedName: name)
    }
    if let linkFollowed, !isFragmentNavigation(to: link), let url = URL(string: link.serialized) {
      return linkFollowed(url)
    }
    navigate(to: link, kind: .push)
  }

  /// Notes the link under the pointer, or that the pointer left the page
  /// (`nil`), for the content view's pointer.
  func hover(at point: Point?) {
    let link = point.flatMap(followableLink(at:))
    if link != hoveredLink {
      hoveredLink = link
    }
  }

  /// The link at `point`, when its scheme is one this engine loads: `http`
  /// and `https` from any page, `file` only from a `file` page, as browsers
  /// keep pages from the network away from the machine's files. Other
  /// schemes (`mailto:`, `javascript:`, `data:`) are not followed.
  private func followableLink(at point: Point) -> WebURL? {
    guard let link = rendered?.link(at: point) else { return nil }
    switch link.scheme {
    case "http", "https": return link
    case "file": return history.current?.url.scheme == "file" ? link : nil
    default: return nil
    }
  }
}

import EngineInterface
import Foundation
import WebKit

/// Finds a loaded document's icons and fetches the best one that loads.
///
/// The links are read from the document with JavaScript, in a content world
/// of their own so the page's scripts cannot see or alter the call. The icon
/// is fetched with `URLSession`, since `WebPage` has no way to fetch a
/// resource for the app, with a copy of WebKit's cookies.
@MainActor
struct WebKitIconLoader {
  /// Returns each `<link>` with an `href` as `[href, rel, sizes]`, the
  /// `href` already resolved against the document's base URL.
  static let linkScript = """
    return Array.from(document.querySelectorAll("link[rel][href]"))
      .map(link => [link.href, link.rel, link.getAttribute("sizes") ?? ""]);
    """

  let webPage: WebPage
  let session: URLSession

  /// The icon of the document `webPage` shows, or `nil` when none loads.
  func load() async -> PageIcon? {
    guard let pageURL = webPage.url else { return nil }

    let links = await iconLinks()
    let candidates = IconLink.ranked(
      links, pixelSize: IconLink.preferredPixelSize, pageURL: pageURL, includesVector: true)
    for url in candidates {
      guard !Task.isCancelled else { return nil }
      let isVector = IconLink(url: url, rel: "icon", sizes: nil).isVector
      let icon =
        isVector ? await WebKitVectorIcon(webPage: webPage).icon(at: url) : await fetch(url)
      if let icon { return icon }
    }
    return nil
  }

  private func iconLinks() async -> [IconLink] {
    let result = try? await webPage.callJavaScript(Self.linkScript, contentWorld: .defaultClient)
    let rows = result as? [[String]] ?? []
    return rows.compactMap { row in
      guard row.count == 3, let url = Self.url(fromHref: row[0]), IconLink.isIconRel(row[1]) else {
        return nil
      }
      return IconLink(url: url, rel: row[1], sizes: row[2].isEmpty ? nil : row[2])
    }
  }

  /// A URL for an `href` the document already resolved. Spaces (allowed in
  /// a `data:` URL) are encoded alone: `URL(string:)` would encode the
  /// `%` signs of the escapes already there again.
  nonisolated static func url(fromHref href: String) -> URL? {
    URL(string: href.replacing(" ", with: "%20"), encodingInvalidCharacters: false)
  }

  /// The image at `url`, or `nil` when it cannot be fetched or is not an
  /// image the system can decode.
  private func fetch(_ url: URL) async -> PageIcon? {
    guard let (data, response) = try? await session.data(from: url) else { return nil }
    if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
      return nil
    }
    guard ImageData.isDecodable(data) else { return nil }

    return PageIcon(url: url, data: data)
  }
}

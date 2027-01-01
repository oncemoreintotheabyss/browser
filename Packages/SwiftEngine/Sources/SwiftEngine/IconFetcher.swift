import DocumentLoader
import EngineInterface
import Foundation
import ImageIO
import WebURL

/// Fetches a document's icon through the page's own transport, so an icon
/// request is made the way the page's was (its cookies, its network rules).
struct IconFetcher: Sendable {
  let transport: any HTTPTransport

  /// The first of the document's icons, best first, that fetches and
  /// decodes as an image, or nil when none does. Only a `file:` page's icon may be a file, as
  /// Fetch says of the rest of what a page loads; icons go out with no client for it to ask.
  @concurrent
  func icon(for document: LoadedDocument) async -> PageIcon? {
    guard let pageURL = URL(string: document.url.serialized) else { return nil }

    let links = IconLinkFinder(document: document).links
    let candidates = IconLink.ranked(
      links, pixelSize: IconLink.preferredPixelSize, pageURL: pageURL)
    let loader = DocumentLoader(transport: transport)
    for url in candidates {
      guard !Task.isCancelled else { return nil }
      guard let webURL = WebURL(url.absoluteString),
        webURL.scheme != "file" || document.url.scheme == "file",
        let response = try? await loader.response(for: webURL)
      else { continue }

      let data = Data(response.body)
      if Self.isDecodableImage(data) {
        return PageIcon(url: url, data: data)
      }
    }
    return nil
  }

  /// Whether the system's image decoders read `data` as an image. A page
  /// served for a missing icon is not one.
  private static func isDecodableImage(_ data: Data) -> Bool {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return false }

    return CGImageSourceGetCount(source) > 0 && CGImageSourceGetType(source) != nil
  }
}

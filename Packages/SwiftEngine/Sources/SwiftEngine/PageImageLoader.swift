import DOM
import DisplayList
import DocumentLoader
import Fetch
import Foundation
import Images
import StyleOutput
import WebURL

/// Fetches and decodes the images of a document's `img` elements.
///
/// Each `src` is resolved against the document's base URL, each distinct
/// URL fetched once (all at the same time) as an image request and decoded
/// with `Images`, and numbered from 1 in tree order. An element whose image
/// cannot be fetched or decoded is left out: it stays a replaced element
/// with nothing to show, sized by its attributes.
///
/// Not yet: `srcset`, `sizes`, and `<picture>`, lazy loading, and showing
/// the page before its images arrive.
struct PageImageLoader {
  let fetcher: any SubresourceFetching
  let documentURL: WebURL
  /// The document's client, which every image request carries.
  let client: RequestClient?

  /// Each `img` element with a `src` that parses, in tree order, and the
  /// URL it names.
  let sources: [(element: NodeID, url: WebURL)]

  init(
    document: LoadedDocument, fetcher: any SubresourceFetching, client: RequestClient? = nil
  ) {
    self.fetcher = fetcher
    self.client = client
    documentURL = document.url
    let base = LinkResolver(
      tree: document.tree.dom, document: document.document, documentURL: document.url
    ).baseURL
    let dom = document.tree.dom
    sources = dom.descendants(of: document.document).compactMap { node in
      guard dom.kind(of: node) == .element, dom.namespaceURI(of: node) == Namespace.html,
        dom.localName(of: node) == "img",
        let source = dom.attribute(localName: "src", namespace: nil, of: node),
        let url = WebURL(source, base: base)
      else { return nil }
      return (node, url)
    }
  }

  func images() async -> PageImages {
    var order: [WebURL] = []
    for (_, url) in sources where !order.contains(url) {
      order.append(url)
    }
    let decoded = await withTaskGroup(of: (Int, DecodedImage?).self) { group in
      for (index, url) in order.enumerated() {
        group.addTask { (index, await image(at: url)) }
      }
      var decoded: [Int: DecodedImage] = [:]
      for await (index, image) in group {
        decoded[index] = image
      }
      return decoded
    }
    var images = PageImages()
    var contents: [WebURL: ReplacedContent] = [:]
    for (index, url) in order.enumerated() {
      guard let image = decoded[index] else { continue }
      let identifier = UInt64(images.decoded.count + 1)
      images.decoded[ImageIdentifier(rawValue: identifier)] = image.image
      contents[url] = ReplacedContent(
        image: identifier,
        naturalWidth: Double(image.naturalDimensions.width),
        naturalHeight: Double(image.naturalDimensions.height),
        pixelWidth: Double(image.image.width),
        pixelHeight: Double(image.image.height)
      )
    }
    for (element, url) in sources {
      images.contents[element] = contents[url]
    }
    return images
  }

  /// How many fetches `images()` makes: one per distinct URL.
  var fetchCount: Int {
    Set(sources.map(\.url)).count
  }

  private func image(at url: WebURL) async -> DecodedImage? {
    var request = Request.image(at: url, for: documentURL)
    request.client = client
    let response = await fetcher.fetch(request)
    // A cross-origin image's response is opaque to scripts, but the user
    // agent shows it all the same.
    let readable = response.internalResponse ?? response
    guard !response.isNetworkError, Status.isOK(readable.status),
      let body = try? await readable.body?.allBytes()
    else { return nil }
    return try? ImageDecoder().decode(Data(body))
  }
}

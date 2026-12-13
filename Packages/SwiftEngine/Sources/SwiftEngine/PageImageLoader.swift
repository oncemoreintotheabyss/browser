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

  /// Each `img` element with a `src` that parses, in tree order, and what
  /// it asks to load.
  let sources: [(element: NodeID, source: ImageSource)]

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
      return (node, ImageSource(url: url, element: .image))
    }
  }

  func images() async -> PageImages {
    await images { _ in }
  }

  /// The images, with `arriving` hearing those decoded so far each time one more is. Each
  /// distinct source is numbered by its place in tree order, so an image keeps its number
  /// however the fetches finish.
  func images(arriving: (PageImages) -> Void) async -> PageImages {
    var order: [ImageSource] = []
    for (_, source) in sources where !order.contains(source) {
      order.append(source)
    }
    return await withTaskGroup(of: (Int, DecodedImage?).self) { group in
      for (index, source) in order.enumerated() {
        group.addTask { (index, await image(from: source)) }
      }
      var images = PageImages()
      for await (index, image) in group {
        guard let image else { continue }
        add(image, numbered: UInt64(index + 1), from: order[index], to: &images)
        arriving(images)
      }
      return images
    }
  }

  /// Puts `image` in `images` as number `number`, shown by every element that asks for `wanted`.
  private func add(
    _ image: DecodedImage, numbered number: UInt64, from wanted: ImageSource,
    to images: inout PageImages
  ) {
    images.decoded[ImageIdentifier(rawValue: number)] = image.image
    let content = ReplacedContent(
      image: number,
      naturalWidth: Double(image.naturalDimensions.width),
      naturalHeight: Double(image.naturalDimensions.height),
      pixelWidth: Double(image.image.width),
      pixelHeight: Double(image.image.height)
    )
    for (element, source) in sources where source == wanted {
      images.contents[element] = content
    }
  }

  /// How many fetches `images()` makes: one per distinct source.
  var fetchCount: Int {
    Set(sources.map(\.source)).count
  }

  private func image(from source: ImageSource) async -> DecodedImage? {
    var request = source.request(for: documentURL)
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

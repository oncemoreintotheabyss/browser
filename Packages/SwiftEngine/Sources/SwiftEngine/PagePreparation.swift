import DocumentLoader
import Fetch
import Style
import Typesetting

/// The work a page does off the main actor once a document has arrived, and
/// again whenever its viewport changes, with how long it took in the log.
struct PagePreparation: Sendable {
  let textMeasurer: any TextMeasuring

  /// What fetches the stylesheets a document links to and imports.
  let subresources: any SubresourceFetching

  /// The document's title, read once per document.
  @concurrent
  func title(of document: LoadedDocument) async -> String {
    DocumentTitle(tree: document.tree.dom, document: document.document).text
  }

  /// The document with its author stylesheets (`style` elements, and
  /// `link rel=stylesheet` and `@import` fetched) and its `img` elements'
  /// images, fetched at the same time, once per document. Every request carries `client`, the
  /// document's, when there is one.
  @concurrent
  func prepare(
    _ document: LoadedDocument, client: RequestClient? = nil
  ) async -> PreparedDocument {
    let start = ContinuousClock.now
    defer {
      TimingLog.log("Stylesheets and images of \(document.url.serialized)", since: start)
    }
    let loader = PageStylesheetLoader(document: document, fetcher: subresources, client: client)
    async let images = PageImageLoader(document: document, fetcher: subresources, client: client)
      .images()
    let policy = client.map { DocumentInlinePolicy(cspList: $0.cspList) }
    let stylesheets = await DocumentStylesheets.authorStylesheets(
      in: document.tree.dom, document: document.document, loader: loader, policy: policy)
    return PreparedDocument(
      loaded: document, stylesheets: stylesheets, images: await images, policy: policy)
  }

  /// The document styled, laid out, and painted for `viewport`.
  @concurrent
  func render(_ document: PreparedDocument, for viewport: Viewport) async -> RenderedPage {
    TimingLog.measure(
      "Style, layout, and paint of \(document.loaded.url.serialized) at \(viewport.size.width) wide"
    ) {
      RenderedPage(
        document: document.loaded,
        authorStylesheets: document.stylesheets,
        images: document.images,
        policy: document.policy,
        viewport: viewport.size,
        scale: viewport.scale,
        textMeasurer: textMeasurer
      )
    }
  }
}

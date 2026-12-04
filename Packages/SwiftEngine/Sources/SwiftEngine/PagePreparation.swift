import DocumentLoader
import Typesetting

/// The work a page does off the main actor once a document has arrived, and
/// again whenever its viewport changes, with how long it took in the log.
struct PagePreparation: Sendable {
  let textMeasurer: any TextMeasuring

  /// The document's title, read once per document.
  @concurrent
  func title(of document: LoadedDocument) async -> String {
    DocumentTitle(tree: document.tree.dom, document: document.document).text
  }

  /// The document styled, laid out, and painted for `viewport`.
  @concurrent
  func render(_ document: LoadedDocument, for viewport: Viewport) async -> RenderedPage {
    TimingLog.measure(
      "Style, layout, and paint of \(document.url.serialized) at \(viewport.size.width) wide"
    ) {
      RenderedPage(
        document: document,
        viewport: viewport.size,
        scale: viewport.scale,
        textMeasurer: textMeasurer
      )
    }
  }
}

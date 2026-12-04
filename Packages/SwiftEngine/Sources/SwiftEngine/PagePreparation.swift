import DocumentLoader
import Typesetting
import os

/// The work a page does off the main actor once a document has arrived, and
/// again whenever its viewport changes, with how long it took in the log.
struct PagePreparation: Sendable {
  private static let logger = Logger(
    subsystem: "io.github.oncemoreintotheabyss.SwiftEngine",
    category: "Timing"
  )

  let textMeasurer: any TextMeasuring

  /// The document's title, read once per document.
  @concurrent
  func title(of document: LoadedDocument) async -> String {
    DocumentTitle(tree: document.tree.dom, document: document.document).text
  }

  /// The document styled, laid out, and painted for `viewport`.
  @concurrent
  func render(_ document: LoadedDocument, for viewport: Viewport) async -> RenderedPage {
    let clock = ContinuousClock()
    let start = clock.now
    let rendered = RenderedPage(
      document: document,
      viewport: viewport.size,
      scale: viewport.scale,
      textMeasurer: textMeasurer
    )
    let elapsed = clock.now - start
    Self.logger.notice(
      """
      Rendered \(document.url.serialized, privacy: .public) at \
      \(viewport.size.width, privacy: .public) wide in \
      \(elapsed.formatted(.units(allowed: [.milliseconds])), privacy: .public): \
      \(rendered.displayList.commands.count, privacy: .public) commands
      """
    )
    return rendered
  }
}

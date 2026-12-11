import DocumentLoader
import Style
import Synchronization

/// A document's stylesheets and images as they arrive, fetched at the same time.
///
/// The page is shown first (`show(with:)`) with the stylesheets it has then. After that,
/// `updates` has the document again, fuller, each time a stylesheet set or an image lands,
/// keeping only the newest while its reader is busy, so a page that renders slower than they
/// arrive renders the latest and skips the rest. It finishes once everything has landed, the
/// last update being the whole document.
final class PageArrivals: Sendable {
  /// What has landed so far.
  private struct Landed {
    /// The stylesheets the page was first shown with; nil until it is.
    var shown: [Stylesheet]?
    /// All the stylesheets, once every one has arrived.
    var all: [Stylesheet]?
    var images = PageImages()
    var imagesAreIn = false
  }

  let document: LoadedDocument
  let policy: DocumentInlinePolicy?
  /// The author stylesheets, all of them, however long they take.
  let stylesheets: Task<[Stylesheet], Never>
  let updates: AsyncStream<PreparedDocument>
  private let continuation: AsyncStream<PreparedDocument>.Continuation
  private let landed = Mutex(Landed())

  init(
    _ document: LoadedDocument, policy: DocumentInlinePolicy?,
    stylesheets loader: ArrivingStylesheets,
    images imageLoader: PageImageLoader
  ) {
    self.document = document
    self.policy = policy
    (updates, continuation) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
    stylesheets = Task {
      await DocumentStylesheets.authorStylesheets(
        in: document.tree.dom, document: document.document, loader: loader, policy: policy)
    }
    let stylesheets = stylesheets
    let images = Task {
      let all = await imageLoader.images { soFar in self.update { $0.images = soFar } }
      self.update {
        $0.images = all
        $0.imagesAreIn = true
      }
    }
    let start = ContinuousClock.now
    let watching = Task {
      let all = await stylesheets.value
      self.update { $0.all = all }
      _ = await images.value
      TimingLog.log("Stylesheets and images of \(document.url.serialized)", since: start)
      self.continuation.finish()
    }
    continuation.onTermination = { _ in
      stylesheets.cancel()
      images.cancel()
      watching.cancel()
    }
  }

  /// The document as first shown, with `stylesheets` (those that have arrived) and the images
  /// decoded so far, and whether anything is still to come.
  func show(with stylesheets: [Stylesheet]) -> (document: PreparedDocument, isComplete: Bool) {
    landed.withLock { landed in
      landed.shown = stylesheets
      return (prepared(landed), landed.all != nil && landed.imagesAreIn)
    }
  }

  /// Stops waiting: nothing more is fetched or reported.
  func cancel() {
    continuation.finish()
  }

  /// Records what landed and, once the page has been shown, reports the document with it.
  private func update(_ change: (inout Landed) -> Void) {
    landed.withLock { landed in
      change(&landed)
      guard landed.shown != nil else { return }
      continuation.yield(prepared(landed))
    }
  }

  private func prepared(_ landed: Landed) -> PreparedDocument {
    PreparedDocument(
      loaded: document, stylesheets: landed.all ?? landed.shown ?? [], images: landed.images,
      policy: policy)
  }
}

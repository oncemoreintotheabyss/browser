import DocumentLoader
import Style
import Synchronization

/// A document's stylesheets and images as they arrive, fetched at the same time.
///
/// The page is shown first (`show(with:areAll:)`) with the stylesheets it has then. After that,
/// `updates` has the document again, fuller, each time a stylesheet set or an image lands,
/// keeping only the newest while its reader is busy, so a page that renders slower than they
/// arrive renders the latest and skips the rest. It finishes once everything has landed, the
/// last update, if there was any, being the whole document. Each update is rendered, so there is
/// none for what does not change the page: an image that failed, or the end of the loading.
final class PageArrivals: Sendable {
  /// What has landed so far.
  private struct Landed {
    /// The stylesheets the page was first shown with; nil until it is.
    var shown: LoadedStylesheets?
    /// All the stylesheets, once every one has arrived.
    var all: LoadedStylesheets?
    var images = PageImages()
    var imagesAreIn: Bool
  }

  let document: LoadedDocument
  let policy: DocumentInlinePolicy?
  private let subresources: KeptSubresources
  /// The author stylesheets, all of them, however long they take.
  let stylesheets: Task<LoadedStylesheets, Never>
  let updates: AsyncStream<PreparedDocument>
  private let continuation: AsyncStream<PreparedDocument>.Continuation
  private let landed: Mutex<Landed>

  init(
    _ document: LoadedDocument, policy: DocumentInlinePolicy?,
    subresources: KeptSubresources
  ) {
    self.document = document
    self.policy = policy
    self.subresources = subresources
    let imageLoader = PageImageLoader(document: document, subresources: subresources)
    landed = Mutex(
      Landed(images: imageLoader.soFar, imagesAreIn: imageLoader.missing.isEmpty))
    (updates, continuation) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
    stylesheets = Task {
      await DocumentStylesheets.load(
        in: document.tree.dom, document: document.document, loader: subresources.stylesheets,
        policy: policy)
    }
    let stylesheets = stylesheets
    let images = Task {
      _ = await imageLoader.images { soFar in self.imagesLanded(soFar) }
      self.landed.withLock { $0.imagesAreIn = true }
    }
    let start = ContinuousClock.now
    let watching = Task {
      self.stylesheetsLanded(await stylesheets.value)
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

  /// The document as first shown, with `stylesheets` (those that have arrived, which may be all
  /// of them) and the images decoded so far, and whether anything is still to come.
  ///
  /// The caller says whether they are all, since it can know before the task that records it
  /// here has run.
  func show(
    with stylesheets: LoadedStylesheets, areAll: Bool
  ) -> (document: PreparedDocument, isComplete: Bool) {
    landed.withLock { landed in
      landed.shown = stylesheets
      if areAll { landed.all = stylesheets }
      return (prepared(landed), landed.all != nil && landed.imagesAreIn)
    }
  }

  /// Stops waiting: nothing more is reported. What is being fetched still arrives, for the
  /// document prepared again, unless its `KeptSubresources` is cancelled too.
  func cancel() {
    continuation.finish()
  }

  /// Records all the stylesheets, unless the page was shown with them.
  private func stylesheetsLanded(_ all: LoadedStylesheets) {
    landed.withLock { landed in
      guard landed.all == nil else { return }
      landed.all = all
      report(landed)
    }
  }

  private func imagesLanded(_ soFar: PageImages) {
    landed.withLock { landed in
      landed.images = soFar
      report(landed)
    }
  }

  /// Once the page has been shown, reports the document with what has landed.
  private func report(_ landed: Landed) {
    guard landed.shown != nil else { return }
    continuation.yield(prepared(landed))
  }

  private func prepared(_ landed: Landed) -> PreparedDocument {
    let stylesheets = landed.all ?? landed.shown ?? LoadedStylesheets()
    return PreparedDocument(
      loaded: document,
      stylesheets: DocumentStylesheets.authorStylesheets(
        in: document.tree.dom, document: document.document, loaded: stylesheets, policy: policy),
      loadedStylesheets: stylesheets, images: landed.images, policy: policy,
      subresources: subresources)
  }
}

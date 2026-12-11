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

  /// How long a document waits for its stylesheets and images before it is shown without the
  /// ones still loading.
  var timeLimit = Duration.seconds(1)

  /// A document prepared in two stages: what can be shown now, and, when the time limit ran
  /// out first, the whole of it once every stylesheet and image has arrived.
  struct Stages: Sendable {
    let first: PreparedDocument
    let rest: Task<PreparedDocument, Never>?
  }

  /// The document's title, read once per document.
  @concurrent
  func title(of document: LoadedDocument) async -> String {
    DocumentTitle(tree: document.tree.dom, document: document.document).text
  }

  /// The document with its author stylesheets (`style` elements, and
  /// `link rel=stylesheet` and `@import` fetched) and its `img` elements'
  /// images, fetched at the same time, once per document. Every request carries `client`, the
  /// document's, when there is one. When they have not all arrived within `timeLimit`, the
  /// first stage has the stylesheets that have and no images, and the rest follows, as a
  /// browser shows a page whose render-blocking stylesheets are slow. `progress` hears the
  /// share of the stylesheet and image fetches started that have finished, each time one does.
  @concurrent
  func prepare(
    _ document: LoadedDocument, client: RequestClient? = nil,
    progress: (@Sendable (Double) -> Void)? = nil
  ) async -> Stages {
    let counter = progress.map { SubresourceProgress(fetching: subresources, report: $0) }
    counter?.expect(fetchCountBeforeReading(document, client: client))
    let fetcher: any SubresourceFetching = counter ?? subresources
    let loader = ArrivingStylesheets(
      loading: PageStylesheetLoader(
        document: document, fetcher: fetcher, importFetcher: counter?.discovered, client: client))
    let whole = Task {
      await prepareWhole(document, loader: loader, images: fetcher, client: client)
    }
    return await withTaskCancellationHandler {
      guard await !Self.finishes(whole, within: timeLimit) else {
        return Stages(first: await whole.value, rest: nil)
      }
      let policy = client.map { DocumentInlinePolicy(cspList: $0.cspList) }
      let stylesheets = await DocumentStylesheets.authorStylesheets(
        in: document.tree.dom, document: document.document, loader: loader.soFar, policy: policy)
      let first = PreparedDocument(loaded: document, stylesheets: stylesheets, policy: policy)
      return Stages(first: first, rest: whole)
    } onCancel: {
      whole.cancel()
    }
  }

  /// The document with all its stylesheets and images, however long they take.
  @concurrent
  func prepareFully(_ document: LoadedDocument, client: RequestClient? = nil) async
    -> PreparedDocument
  {
    let stages = await prepare(document, client: client)
    guard let rest = stages.rest else { return stages.first }
    return await rest.value
  }

  /// The stylesheet and image fetches the document names itself, known before any starts.
  private func fetchCountBeforeReading(_ document: LoadedDocument, client: RequestClient?) -> Int {
    let policy = client.map { DocumentInlinePolicy(cspList: $0.cspList) }
    let stylesheets = DocumentStylesheets.fetchCountBeforeReading(
      in: document.tree.dom, document: document.document, policy: policy)
    let images = PageImageLoader(document: document, fetcher: subresources).fetchCount
    return stylesheets + images
  }

  /// Whether `task` ends before `limit` has passed.
  private static func finishes(
    _ task: Task<PreparedDocument, Never>, within limit: Duration
  ) async -> Bool {
    let (ends, continuation) = AsyncStream<Bool>.makeStream()
    let finishing = Task {
      _ = await task.value
      continuation.yield(true)
    }
    let timing = Task {
      try? await Task.sleep(for: limit)
      continuation.yield(false)
    }
    var iterator = ends.makeAsyncIterator()
    let finished = await iterator.next() ?? false
    timing.cancel()
    finishing.cancel()
    continuation.finish()
    return finished
  }

  private func prepareWhole(
    _ document: LoadedDocument, loader: ArrivingStylesheets,
    images imageFetcher: any SubresourceFetching, client: RequestClient?
  ) async -> PreparedDocument {
    let start = ContinuousClock.now
    defer {
      TimingLog.log("Stylesheets and images of \(document.url.serialized)", since: start)
    }
    async let images = PageImageLoader(document: document, fetcher: imageFetcher, client: client)
      .images()
    let policy = client.map { DocumentInlinePolicy(cspList: $0.cspList) }
    let stylesheets = await DocumentStylesheets.authorStylesheets(
      in: document.tree.dom, document: document.document, loader: loader, policy: policy)
    return PreparedDocument(
      loaded: document, stylesheets: stylesheets, images: await images, policy: policy)
  }

  /// The document styled, laid out, and painted for `viewport`, on a thread with stack enough
  /// for a deeply nested document.
  @concurrent
  func render(_ document: PreparedDocument, for viewport: Viewport) async -> RenderedPage {
    let textMeasurer = textMeasurer
    return await DeepStackThread.run {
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
}

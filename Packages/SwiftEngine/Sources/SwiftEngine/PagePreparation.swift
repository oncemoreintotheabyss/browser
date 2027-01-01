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

  /// How long a document waits for its stylesheets before it is shown without the ones still
  /// loading. It never waits for its images.
  var timeLimit = Duration.seconds(1)

  /// A document prepared in stages: what can be shown now, and, when stylesheets or images are
  /// still loading, the document again as they land.
  struct Stages: Sendable {
    let first: PreparedDocument
    let rest: PageArrivals?
  }

  /// The document's title, read once per document.
  @concurrent
  func title(of document: LoadedDocument) async -> String {
    DocumentTitle(tree: document.tree.dom, document: document.document).text
  }

  /// The document with its author stylesheets (`style` elements, and
  /// `link rel=stylesheet` and `@import` fetched) and its `img` elements'
  /// images, fetched at the same time, once per document. Every request carries `client`, the
  /// document's, when there is one. The first stage comes once the stylesheets are in, or after
  /// `timeLimit` with those that have arrived, as a browser shows a page whose render-blocking
  /// stylesheets are slow; it has the images decoded by then, and the rest follow as they
  /// land. `progress` hears the share of the stylesheet and image fetches counted that have
  /// finished, each time one does.
  @concurrent
  func prepare(
    _ document: LoadedDocument, client: RequestClient? = nil,
    progress: (@Sendable (Double) -> Void)? = nil
  ) async -> Stages {
    let counter = progress.map { SubresourceProgress(fetching: subresources, report: $0) }
    let fetcher: any SubresourceFetching = counter ?? subresources
    let kept = KeptSubresources(
      stylesheets: ArrivingStylesheets(
        loading: PageStylesheetLoader(
          document: document, fetcher: fetcher, importFetcher: counter?.discovered,
          client: client)),
      fetcher: fetcher, client: client)
    let policy = client.map { DocumentInlinePolicy(cspList: $0.cspList) }
    counter?.expect(fetchCountBeforeReading(document, policy: policy, subresources: kept))
    let arrivals = PageArrivals(document, policy: policy, subresources: kept)
    return await withTaskCancellationHandler {
      guard await Self.finishes(arrivals.stylesheets, within: timeLimit) else {
        return await stages(arrivals, withWhatHasArrivedIn: kept)
      }
      return stages(arrivals, with: await arrivals.stylesheets.value, areAll: true)
    } onCancel: {
      arrivals.cancel()
      kept.cancel()
    }
  }

  /// `document`, which a script made of `earlier`, prepared with what has already been fetched,
  /// at once; what it newly asks for follows as it lands.
  @concurrent
  func prepareAgain(_ document: LoadedDocument, from earlier: PreparedDocument) async -> Stages {
    let arrivals = PageArrivals(
      document, policy: earlier.policy, subresources: earlier.subresources)
    return await stages(arrivals, withWhatHasArrivedIn: earlier.subresources)
  }

  private func stages(
    _ arrivals: PageArrivals, withWhatHasArrivedIn kept: KeptSubresources
  ) async -> Stages {
    let document = arrivals.document
    let soFar = kept.stylesheets.soFar
    let stylesheets = await DocumentStylesheets.authorStylesheets(
      in: document.tree.dom, document: document.document, loader: soFar, policy: arrivals.policy)
    return stages(arrivals, with: stylesheets, areAll: !soFar.leftSomeOut)
  }

  private func stages(
    _ arrivals: PageArrivals, with stylesheets: [Stylesheet], areAll: Bool
  ) -> Stages {
    let (first, isComplete) = arrivals.show(with: stylesheets, areAll: areAll)
    guard !isComplete else {
      arrivals.cancel()
      return Stages(first: first, rest: nil)
    }
    return Stages(first: first, rest: arrivals)
  }

  /// The document with all its stylesheets and images, however long they take.
  @concurrent
  func prepareFully(_ document: LoadedDocument, client: RequestClient? = nil) async
    -> PreparedDocument
  {
    let stages = await prepare(document, client: client)
    guard let rest = stages.rest else { return stages.first }
    var whole = stages.first
    for await fuller in rest.updates {
      whole = fuller
    }
    return whole
  }

  /// The stylesheet and image fetches the document names itself, known before any starts.
  private func fetchCountBeforeReading(
    _ document: LoadedDocument, policy: DocumentInlinePolicy?, subresources: KeptSubresources
  ) -> Int {
    let stylesheets = DocumentStylesheets.fetchCountBeforeReading(
      in: document.tree.dom, document: document.document, policy: policy)
    let images = PageImageLoader(document: document, subresources: subresources).missing.count
    return stylesheets + images
  }

  /// Whether `task` ends before `limit` has passed.
  private static func finishes<Value: Sendable>(
    _ task: Task<Value, Never>, within limit: Duration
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

  /// The document styled, laid out, and painted for `viewport`, on a thread with stack enough
  /// for a deeply nested document.
  @concurrent
  func render(_ document: PreparedDocument, for viewport: Viewport) async -> RenderedPage {
    let textMeasurer = textMeasurer
    let place = TextFilePlace.stylesheet(for: document.loaded, in: viewport)
    let stylesheets = document.stylesheets + (place.map { [$0] } ?? [])
    return await DeepStackThread.run {
      TimingLog.measure(
        "Style, layout, and paint of \(document.loaded.url.serialized) at \(viewport.size.width) wide"
      ) {
        RenderedPage(
          document: document.loaded,
          authorStylesheets: stylesheets,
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

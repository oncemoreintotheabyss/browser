import Style
import Synchronization

/// Loads stylesheets through another loader and keeps each one as it arrives, so a page shown
/// before all of them have can be styled with those that have (`soFar`), and one a script
/// changed asks only for the new ones.
final class ArrivingStylesheets: StylesheetLoading {
  /// A stylesheet request: its URL as written, and the URL it is resolved against.
  private struct Request: Hashable {
    let url: String
    let baseURL: String?
  }

  /// Answers with the stylesheets that have arrived, and nil for those still loading, as a
  /// failed fetch is: they are left out.
  final class SoFar: StylesheetLoading {
    private let source: ArrivingStylesheets
    private let hasLeftSomeOut = Mutex(false)

    fileprivate init(source: ArrivingStylesheets) {
      self.source = source
    }

    /// Whether it has been asked for a stylesheet that was still loading. One that failed is
    /// not coming, so leaving it out does not count.
    var leftSomeOut: Bool { hasLeftSomeOut.withLock(\.self) }

    func loadStylesheet(url: String, baseURL: String?) async -> FetchedStylesheet? {
      guard let ending = source.kept.ending(of: Request(url: url, baseURL: baseURL)) else {
        hasLeftSomeOut.withLock { $0 = true }
        return nil
      }
      return ending
    }
  }

  private let loader: any StylesheetLoading
  private let kept = KeptAnswers<Request, FetchedStylesheet>()

  init(loading loader: any StylesheetLoading) {
    self.loader = loader
  }

  /// The stylesheets that have arrived by the time each is asked for.
  var soFar: SoFar { SoFar(source: self) }

  func loadStylesheet(url: String, baseURL: String?) async -> FetchedStylesheet? {
    await kept.answer(to: Request(url: url, baseURL: baseURL)) { [loader] in
      await loader.loadStylesheet(url: url, baseURL: baseURL)
    }
  }

  /// Stops loading: what has not arrived is left out.
  func cancel() {
    kept.cancel()
  }
}

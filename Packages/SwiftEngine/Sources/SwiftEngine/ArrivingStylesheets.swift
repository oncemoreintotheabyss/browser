import Style
import Synchronization

/// Loads stylesheets through another loader and keeps each one as it arrives, so a page shown
/// before all of them have can be styled with those that have (`soFar`).
final class ArrivingStylesheets: StylesheetLoading {
  /// A stylesheet request: its URL as written, and the URL it is resolved against.
  private struct Request: Hashable {
    let url: String
    let baseURL: String?
  }

  /// Answers with the stylesheets that have arrived, and nil for those still loading, as a
  /// failed fetch is: they are left out.
  struct SoFar: StylesheetLoading {
    let source: ArrivingStylesheets

    func loadStylesheet(url: String, baseURL: String?) async -> FetchedStylesheet? {
      source.arrived(Request(url: url, baseURL: baseURL))
    }
  }

  private let loader: any StylesheetLoading
  private let fetched = Mutex<[Request: FetchedStylesheet]>([:])

  init(loading loader: any StylesheetLoading) {
    self.loader = loader
  }

  var soFar: SoFar { SoFar(source: self) }

  func loadStylesheet(url: String, baseURL: String?) async -> FetchedStylesheet? {
    let stylesheet = await loader.loadStylesheet(url: url, baseURL: baseURL)
    if let stylesheet {
      fetched.withLock { $0[Request(url: url, baseURL: baseURL)] = stylesheet }
    }
    return stylesheet
  }

  private func arrived(_ request: Request) -> FetchedStylesheet? {
    fetched.withLock { $0[request] }
  }
}

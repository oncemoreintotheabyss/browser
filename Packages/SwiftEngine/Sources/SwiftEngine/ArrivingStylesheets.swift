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

  /// How a stylesheet's fetch ended.
  private enum Answer {
    case arrived(FetchedStylesheet)
    case failed
  }

  private struct State {
    var answers: [Request: Answer] = [:]
    var soFarLeftSomeOut = false
  }

  /// Answers with the stylesheets that have arrived, and nil for those still loading, as a
  /// failed fetch is: they are left out.
  struct SoFar: StylesheetLoading {
    let source: ArrivingStylesheets

    func loadStylesheet(url: String, baseURL: String?) async -> FetchedStylesheet? {
      source.answerSoFar(to: Request(url: url, baseURL: baseURL))
    }
  }

  private let loader: any StylesheetLoading
  private let state = Mutex(State())

  init(loading loader: any StylesheetLoading) {
    self.loader = loader
  }

  var soFar: SoFar { SoFar(source: self) }

  /// Whether `soFar` has been asked for a stylesheet that was still loading. One that failed is
  /// not coming, so leaving it out does not count.
  var soFarLeftSomeOut: Bool { state.withLock(\.soFarLeftSomeOut) }

  func loadStylesheet(url: String, baseURL: String?) async -> FetchedStylesheet? {
    let stylesheet = await loader.loadStylesheet(url: url, baseURL: baseURL)
    let answer = stylesheet.map(Answer.arrived) ?? .failed
    state.withLock { $0.answers[Request(url: url, baseURL: baseURL)] = answer }
    return stylesheet
  }

  private func answerSoFar(to request: Request) -> FetchedStylesheet? {
    state.withLock { state in
      switch state.answers[request] {
      case .arrived(let stylesheet): return stylesheet
      case .failed: return nil
      case nil:
        state.soFarLeftSomeOut = true
        return nil
      }
    }
  }
}

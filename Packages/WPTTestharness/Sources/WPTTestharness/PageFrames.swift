import Foundation
import ScriptEngineInterface

/// The documents of a test page's iframes, loaded as the page itself is: fetched through the
/// run's fetcher when it has one (wptserve), or read from the checkout as the server would
/// serve them when it does not. Each one loads as a task of the page's run (a fetch's answer,
/// or a timer due now), so the harness waits for it.
@MainActor
final class PageFrames: FrameLoading {
  private let page: TestharnessPage
  private let timers: any TimerScheduling
  private let fetches: PageFetches?

  init(page: TestharnessPage, timers: any TimerScheduling, fetches: PageFetches? = nil) {
    self.page = page
    self.timers = timers
    self.fetches = fetches
  }

  /// How many documents are still to load.
  private var pending = 0
  private var idleActions: [@MainActor () -> Void] = []

  /// Runs `action` once no document is left to load: now, or after the last one loads.
  func whenIdle(_ action: @escaping @MainActor () -> Void) {
    guard pending > 0 else { return action() }
    idleActions.append(action)
  }

  func loadFrame(_ source: FrameSource, navigation: FrameNavigation) {
    pending += 1
    switch source {
    case .srcdoc(let markup):
      // A srcdoc document's relative URLs resolve against its parent's base URL, which the
      // page's own URL stands for here.
      let document = FrameDocument(html: markup, url: "about:srcdoc", baseURL: page.url)
      runAsTask { self.load(document, into: navigation) }
    case .url(let url):
      if let fetches {
        fetch(url, through: fetches, navigation: navigation)
      } else {
        let document = FrameDocument(html: servedFile(at: url), url: url, baseURL: url)
        runAsTask { self.load(document, into: navigation) }
      }
    }
  }

  /// Fetches the document as a navigation does. A network error loads an empty document, as a
  /// browser's error page would.
  private func fetch(_ url: String, through fetches: PageFetches, navigation: FrameNavigation) {
    let request = ResourceRequest(url: url, mode: "navigate", credentials: "include")
    fetches.fetch(request) { [weak self] response in
      let html = response.map { String(decoding: $0.body, as: UTF8.self) } ?? ""
      let location = response?.url ?? url
      self?.load(FrameDocument(html: html, url: location, baseURL: location), into: navigation)
    }
  }

  private func load(_ document: FrameDocument, into navigation: FrameNavigation) {
    document.load(into: navigation, page: page)
    pending -= 1
    guard pending == 0 else { return }
    let actions = idleActions
    idleActions = []
    for action in actions { action() }
  }

  private func runAsTask(_ task: @escaping @MainActor () -> Void) {
    _ = timers.startTimer(timeout: 0, isRepeating: false, fire: task)
  }

  /// The markup the server would serve for `url`: the file at its path in the checkout, with
  /// the server's substitutions when its name asks for them, or nothing for a file that is not
  /// there, another site's URL, or a handler the server runs.
  private func servedFile(at url: String) -> String {
    guard let parsed = URL(string: url), parsed.host()?.hasSuffix("web-platform.test") == true
    else { return "" }
    let path = parsed.path(percentEncoded: false)
    guard !path.hasSuffix(".py"),
      let text = try? String(contentsOf: page.root.appending(path: path), encoding: .utf8)
    else { return "" }
    return ServerSubstitutions.applies(toPath: path) ? ServerSubstitutions.apply(to: text) : text
  }
}

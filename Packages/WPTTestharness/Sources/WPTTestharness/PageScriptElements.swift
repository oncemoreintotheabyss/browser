import DOM
import PageScripts
import ScriptEngineInterface

/// The `script` elements a test page's scripts insert, prepared as a browser would: an
/// inline one runs at once; an external one is fetched as a script through the run's fetcher
/// when it has one (wptserve), or read from the checkout when it does not, then runs and fires
/// `load` as a task of the page's run, or fires `error` when it cannot be had.
///
/// https://html.spec.whatwg.org/multipage/scripting.html#prepare-the-script-element
@MainActor
final class PageScriptElements: ScriptElementLoading {
  private let page: TestharnessPage
  private let timers: any TimerScheduling
  private let fetches: PageFetches?
  private let policy: PageScriptPolicy

  /// `policy` checks each script against its document's Content Security Policy: a blocked
  /// inline one does not run, and a blocked external one fires `error`, as its fetch's
  /// network error would.
  init(
    page: TestharnessPage, timers: any TimerScheduling, fetches: PageFetches? = nil,
    policy: PageScriptPolicy = PageScriptPolicy(checking: nil)
  ) {
    self.page = page
    self.timers = timers
    self.fetches = fetches
    self.policy = policy
  }

  func prepareScript(_ preparation: ScriptElementPreparation, in host: DocumentHost) {
    let dom = host.tree.dom
    let element = preparation.element
    switch InsertedScript(element, in: dom) {
    case nil:
      // Module scripts do not run yet (#473): an external one fires `error`, so a page
      // waiting on it goes on.
      if ScriptType(of: element, in: dom) == .module, dom.hasAttribute("src", of: element) {
        runAsTask { preparation.fireError() }
      }
    case .inline(let childText):
      let text = preparation.sourceText ?? childText
      guard !text.isEmpty,
        policy.allowsInline(
          element, text: text, isParserInserted: false, in: dom, reportingTo: host)
      else { return }
      let documentURL = dom.url(of: dom.nodeDocument(of: element))
      preparation.run(ScriptSource(text: text, url: documentURL))
    case .emptySource:
      runAsTask { preparation.fireError() }
    case .external:
      guard let url = preparation.sourceURL,
        policy.allowsRequest(
          for: element, url: url, isParserInserted: false, in: dom, reportingTo: host)
      else { return runAsTask { preparation.fireError() } }
      if let fetches {
        var request = ScriptRequest(element, url: url, in: dom, client: host.resourceClient)
          .resourceRequest
        request.blobURLEntry = preparation.blobURLEntry
        fetches.fetch(request) { response in
          Self.finish(preparation, with: response, host: host)
        }
      } else {
        let text = page.servedFile(at: url)
        runAsTask { Self.finish(preparation, text: text, url: url) }
      }
    }
  }

  /// "Fetch a classic script", from its response on: a network error, or a status that is
  /// not ok, fires `error`; otherwise the body, decoded by the `charset` its `Content-Type`
  /// names or else UTF-8, runs, and `load` fires.
  ///
  /// https://html.spec.whatwg.org/multipage/webappapis.html#fetch-a-classic-script
  private static func finish(
    _ preparation: ScriptElementPreparation, with response: ResourceResponse?,
    host: DocumentHost
  ) {
    guard let response, response.type == "opaque" || (200...299).contains(response.status)
    else { return preparation.fireError() }
    // "Extract a MIME type" reads the header list's values combined, carrying a charset
    // from one value to the next.
    let contentTypes = response.headers.filter { $0.name.lowercased() == "content-type" }
    let combined = contentTypes.map(\.value).joined(separator: ", ")
    let mimeType = contentTypes.isEmpty ? nil : host.mimeTypes?.extract(fromContentType: combined)
    let charset = mimeType?.parameters["charset"] ?? "utf-8"
    let text =
      host.encodings?.decode(response.body, fallbackLabel: charset)
      ?? String(decoding: response.body, as: UTF8.self)
    finish(preparation, text: text, url: response.url)
  }

  private static func finish(_ preparation: ScriptElementPreparation, text: String?, url: String) {
    guard let text else { return preparation.fireError() }
    preparation.run(ScriptSource(text: text, url: url))
    preparation.fireLoad()
  }

  private func runAsTask(_ task: @escaping @MainActor () -> Void) {
    _ = timers.startTimer(timeout: 0, isRepeating: false, fire: task)
  }
}

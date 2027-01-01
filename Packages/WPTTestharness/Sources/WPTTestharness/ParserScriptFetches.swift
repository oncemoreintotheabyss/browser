import DOM
import DocumentParser
import PageScripts
import ScriptEngineInterface

/// The external scripts in a document's markup, fetched through the run's fetcher as the
/// parser reaches each.
///
/// The parser waits for every one, even a `defer` or `async` script, whose turn to run comes
/// later: the handler the parser calls is synchronous, and a fetch finished now keeps the
/// documents of a page's frames in one order on every run.
///
/// https://html.spec.whatwg.org/multipage/scripting.html#prepare-the-script-element
@MainActor
struct ParserScriptFetches {
  let fetches: PageFetches

  /// The URL prefix of the harness's own scripts, which stay those read from the checkout:
  /// some are this package's rather than the server's, and no page tests how they load.
  let harnessPrefix: String

  init(fetches: PageFetches, origin: String) {
    self.fetches = fetches
    harnessPrefix = origin + "/resources/"
  }

  /// Fetches the script `element`'s `source` names and hands it to `runner`; hands it none,
  /// and fires `error`, when it cannot be had.
  func fetch(
    _ source: String, of element: NodeID, for runner: inout PageScriptRunner,
    in tree: inout DocumentTree, host: DocumentHost
  ) {
    let document = tree.dom.nodeDocument(of: element)
    let url = host.urls?.parse(source, base: Self.baseURL(of: document, in: tree, host: host))?.href
    if let url, staysFromCheckout(url, isRead: runner.externalScripts[source] != nil) { return }
    host.document = document
    let script = url.flatMap { url in
      host.lending(&tree) {
        let request = ScriptRequest(
          element, url: url, in: host.tree.dom, client: host.resourceClient)
        let response = fetches.fetchSynchronously(request.resourceRequest)
        return ScriptResponse.source(of: element, from: response, host: host)
      }
    }
    runner.externalScripts[source] = script
    if script == nil { host.scriptElementEvents?.fireError(at: element) }
  }

  /// Whether the script at `url` stays the one read from the checkout, if there is one: the
  /// harness's own, and one `isRead` that has the server's hosts and ports written into it.
  /// The page's URL has the server's usual ports (`ServerSubstitutions`), so a script that
  /// names the ports the run's server really has would not agree with it.
  private func staysFromCheckout(_ url: String, isRead: Bool) -> Bool {
    url.hasPrefix(harnessPrefix)
      || (isRead && ServerSubstitutions.apply(to: ServerRequest(url: url)))
  }

  private static func baseURL(
    of document: NodeID, in tree: DocumentTree, host: DocumentHost
  ) -> String {
    host.baseURLs?.baseURL(of: document, in: tree.dom)
      ?? tree.dom.aboutBaseURL(of: document) ?? tree.dom.url(of: document)
  }
}

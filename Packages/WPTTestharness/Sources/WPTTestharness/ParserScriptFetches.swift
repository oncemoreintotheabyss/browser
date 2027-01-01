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
    if let url, url.hasPrefix(harnessPrefix) { return }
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

  private static func baseURL(
    of document: NodeID, in tree: DocumentTree, host: DocumentHost
  ) -> String {
    host.baseURLs?.baseURL(of: document, in: tree.dom)
      ?? tree.dom.aboutBaseURL(of: document) ?? tree.dom.url(of: document)
  }
}
